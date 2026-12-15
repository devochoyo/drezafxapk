import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'internet.dart';

/// The website that is wrapped by the app.
const String kHomeUrl = 'https://freedrezafx.onrender.com';

/// Makes the page fit the screen (no "zoomed in" look) even if the site's
/// viewport tag is missing or not mobile-friendly.
const String _fitJs = '''
(function () {
  var m = document.querySelector('meta[name=viewport]');
  if (!m) { m = document.createElement('meta'); m.name = 'viewport'; document.head.appendChild(m); }
  if (!/width\\s*=\\s*device-width/.test(m.content || '')) {
    m.content = 'width=device-width, initial-scale=1, viewport-fit=cover';
  }
  var s = document.getElementById('dz-fit') || document.createElement('style');
  s.id = 'dz-fit';
  s.textContent = 'html{-webkit-text-size-adjust:100%;text-size-adjust:100%;-webkit-tap-highlight-color:transparent;}';
  document.head.appendChild(s);
})();
''';

class AppScreen extends StatefulWidget {
  const AppScreen({super.key});

  @override
  State<AppScreen> createState() => _AppScreenState();
}

class _AppScreenState extends State<AppScreen> with WidgetsBindingObserver {
  late final WebViewController _web;
  StreamSubscription<List<ConnectivityResult>>? _connSub;
  Timer? _poll;

  bool _offline = false; // show the internet screen on top of the web page
  bool _ready = false; // a page has finished loading successfully
  bool _pageFailed = false;
  bool _retrying = false;
  bool _checking = false;
  int _autoRetries = 0;
  String _lastUrl = kHomeUrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initWebView();
    _initConnectivity();
  }

  // ---------------------------------------------------------------- WebView

  void _initWebView() {
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(DzColors.bg)
      ..enableZoom(false)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (url) {
          _lastUrl = url;
          _pageFailed = false;
        },
        onPageFinished: (url) async {
          if (_pageFailed) return;
          try {
            await _web.runJavaScript(_fitJs);
          } catch (_) {}
          _autoRetries = 0;
          if (mounted && !_ready) setState(() => _ready = true);
        },
        onWebResourceError: _onWebError,
        onNavigationRequest: _onNavigation,
      ));

    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      // Ignore the phone's font-size setting so the page is never over-zoomed.
      platform.setTextZoom(100);
    }

    controller.loadRequest(Uri.parse(kHomeUrl));
    _web = controller;
  }

  Future<NavigationDecision> _onNavigation(NavigationRequest request) async {
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.navigate;
    if (uri.scheme == 'http' || uri.scheme == 'https' || uri.scheme == 'about' || uri.scheme == 'data' || uri.scheme == 'blob') {
      return NavigationDecision.navigate;
    }
    // tel:, mailto:, intent:, etc. are handed to the system.
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    return NavigationDecision.prevent;
  }

  Future<void> _onWebError(WebResourceError error) async {
    if (error.isForMainFrame == false) return;
    _pageFailed = true;
    if (mounted && _ready) setState(() => _ready = false);

    await _checkNow();
    if (!mounted || _offline) return; // the internet screen takes over

    // Online but the page failed (e.g. server waking up): quietly try again.
    if (_autoRetries < 4) {
      _autoRetries++;
      await Future.delayed(const Duration(seconds: 3));
      if (mounted && !_offline) _web.loadRequest(Uri.parse(_lastUrl));
    }
  }

  // ------------------------------------------------------------ Connectivity

  void _initConnectivity() {
    _connSub = Connectivity().onConnectivityChanged.listen((results) {
      if (results.isEmpty || results.every((r) => r == ConnectivityResult.none)) {
        _setOnline(false); // instant reaction when the connection drops
      } else {
        _checkNow();
      }
    });
    _checkNow();
    _poll = Timer.periodic(const Duration(seconds: 4), (_) => _checkNow());
  }

  Future<bool> _hasInternet() async {
    try {
      final r = await InternetAddress.lookup(Uri.parse(kHomeUrl).host)
          .timeout(const Duration(seconds: 4));
      return r.isNotEmpty && r.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> _checkNow() async {
    if (_checking) return;
    _checking = true;
    final online = await _hasInternet();
    _checking = false;
    if (mounted) _setOnline(online);
  }

  void _setOnline(bool online) {
    if (!online) {
      if (!_offline) setState(() => _offline = true);
      return;
    }
    if (_offline) {
      setState(() {
        _offline = false;
        _retrying = false;
      });
      _restore();
    }
  }

  /// Connection is back: reload the page the user was on.
  void _restore() {
    if (_pageFailed || !_ready) {
      _web.loadRequest(Uri.parse(_lastUrl));
    } else {
      _web.reload();
    }
  }

  Future<void> _onRetry() async {
    setState(() => _retrying = true);
    final started = DateTime.now();
    final online = await _hasInternet();
    final left = const Duration(milliseconds: 900) - DateTime.now().difference(started);
    if (left > Duration.zero) await Future.delayed(left);
    if (!mounted) return;
    if (online) {
      _setOnline(true);
    } else {
      setState(() => _retrying = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkNow();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connSub?.cancel();
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _onBack() async {
    if (_offline) {
      SystemNavigator.pop();
      return;
    }
    if (await _web.canGoBack()) {
      await _web.goBack();
    } else {
      SystemNavigator.pop();
    }
  }

  // ------------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    final showSplash = !_ready && !_offline;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        backgroundColor: DzColors.bg,
        body: Stack(
          children: [
            SafeArea(child: WebViewWidget(controller: _web)),
            // Loading cover (also hides the browser's own error page).
            IgnorePointer(
              ignoring: !showSplash,
              child: AnimatedOpacity(
                opacity: showSplash ? 1 : 0,
                duration: const Duration(milliseconds: 350),
                child: const _Splash(),
              ),
            ),
            // Internet screen overlaps the web page instantly.
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _offline
                  ? SizedBox.expand(
                      key: const ValueKey('offline'),
                      child: InternetScreen(onRetry: _onRetry, retrying: _retrying),
                    )
                  : const SizedBox.shrink(key: ValueKey('online')),
            ),
          ],
        ),
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: DzColors.bg,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const LogoMark(size: 64),
          const SizedBox(height: 18),
          Text.rich(TextSpan(children: [
            TextSpan(text: 'Dreza ', style: dzText(26, FontWeight.w700, const Color(0xFFD1D4DC))),
            TextSpan(text: 'Fx', style: dzText(26, FontWeight.w700, DzColors.green)),
          ])),
          const SizedBox(height: 28),
          const SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: DzColors.green),
          ),
        ],
      ),
    );
  }
}
