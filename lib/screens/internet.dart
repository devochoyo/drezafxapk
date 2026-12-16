import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Design tokens taken from the DrezaFx UI.
class DzColors {
  static const bg = Color(0xFF131722);
  static const disc = Color(0xFF1E2133);
  static const green = Color(0xFF10B981);
  static const greenDark = Color(0xFF059669);
  static const red = Color(0xFFF6465D);
  static const wifi = Color(0xFF9AA0AE);
  static const muted = Color(0xFF8B8F9C);
}

TextStyle dzText(double size, FontWeight w, Color c,
        {double? height, double? letterSpacing}) =>
    TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      fontWeight: w,
      color: c,
      height: height,
      letterSpacing: letterSpacing,
      decoration: TextDecoration.none,
      fontVariations: [FontVariation('wght', w.value.toDouble())],
    );

/// The three-candle DrezaFx mark (same artwork as the app icon).
class LogoMark extends StatelessWidget {
  final double size;
  const LogoMark({super.key, this.size = 52});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size * 0.96, size), painter: _LogoPainter());
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 48;
    canvas.save();
    canvas.scale(k);
    final red = Paint()..color = DzColors.red;
    final grn = Paint()..color = const Color(0xFF34D399);
    final teal = Paint()..color = DzColors.green;
    final wick = Paint()
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    RRect r(double x, double y, double w, double h) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), const Radius.circular(1.6));
    canvas.drawLine(const Offset(6, 25), const Offset(6, 43), wick..color = DzColors.red);
    canvas.drawRRect(r(3, 30, 6, 10), red);
    canvas.drawLine(const Offset(22, 12), const Offset(22, 38), wick..color = DzColors.green);
    canvas.drawRRect(r(19, 17, 6, 17), teal);
    canvas.drawLine(const Offset(38, 2), const Offset(38, 34), wick..color = const Color(0xFF34D399));
    canvas.drawRRect(r(35, 7, 6, 22), grn);
    canvas.drawLine(
        const Offset(1, 47),
        const Offset(47, 47),
        Paint()
          ..color = DzColors.green.withValues(alpha: 0.9)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Full-screen "No internet connection" page.
///
/// Laid out on a 1080 x 2160 design canvas (same as the reference image) and
/// scaled to fit any screen, so it looks identical everywhere.
class InternetScreen extends StatefulWidget {
  final VoidCallback onRetry;
  final bool retrying;
  const InternetScreen({super.key, required this.onRetry, this.retrying = false});

  @override
  State<InternetScreen> createState() => _InternetScreenState();
}

class _InternetScreenState extends State<InternetScreen> with TickerProviderStateMixin {
  static const double _pw = 1080, _ph = 2160; // portrait canvas

  late final AnimationController _enter =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..forward();
  late final AnimationController _loop =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat();
  late final AnimationController _spin =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  Animation<double> _iv(double b, double e, [Curve c = Curves.easeOutCubic]) =>
      CurvedAnimation(parent: _enter, curve: Interval(b, e, curve: c));

  late final _aHeader = _iv(0.0, 0.35);
  late final _aCircle = _iv(0.05, 0.60, Curves.easeOutBack);
  late final _aSlash = _iv(0.35, 0.75, Curves.easeOut);
  late final _aBadge = _iv(0.30, 0.60);
  late final _aTitle = _iv(0.40, 0.70);
  late final _aSub = _iv(0.50, 0.80);
  late final _aBtn = _iv(0.60, 0.90);
  late final _aNote = _iv(0.75, 1.0);

  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    if (widget.retrying) _spin.repeat();
  }

  @override
  void didUpdateWidget(covariant InternetScreen old) {
    super.didUpdateWidget(old);
    if (widget.retrying && !_spin.isAnimating) {
      _spin.repeat();
    } else if (!widget.retrying && _spin.isAnimating) {
      _spin.stop();
      _spin.value = 0;
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _loop.dispose();
    _spin.dispose();
    super.dispose();
  }

  Widget _reveal(Animation<double> a, Widget child, {double dy = 44}) => AnimatedBuilder(
        animation: a,
        child: child,
        builder: (_, c) => Opacity(
          opacity: a.value.clamp(0.0, 1.0),
          child: Transform.translate(offset: Offset(0, (1 - a.value) * dy), child: c),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return MediaQuery(
      data: mq.copyWith(textScaler: TextScaler.noScaling),
      child: Material(
        color: DzColors.bg,
        child: LayoutBuilder(builder: (context, box) {
          // Landscape gets its own 2160 x 1080 canvas instead of a tiny portrait one.
          final land = box.maxWidth > box.maxHeight;
          final cw = land ? _ph : _pw;
          final ch = land ? _pw : _ph;
          final s = math.min(box.maxWidth / cw, box.maxHeight / ch);
          final ox = (box.maxWidth - cw * s) / 2;
          final oy = (box.maxHeight - ch * s) / 2;
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _BackdropPainter(s: s, ox: ox, oy: oy, gy: land ? 540 : 880, t: _loop),
                ),
              ),
              Positioned(
                left: ox,
                top: oy,
                width: cw * s,
                height: ch * s,
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(width: cw, height: ch, child: land ? _canvasLandscape() : _canvas()),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _canvas() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Logo
        Positioned(
          top: 175,
          left: 0,
          right: 0,
          child: _reveal(
            _aHeader,
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const LogoMark(size: 52),
                const SizedBox(width: 40),
                Text.rich(TextSpan(children: [
                  TextSpan(text: 'Dreza ', style: dzText(50, FontWeight.w700, const Color(0xFFD1D4DC))),
                  TextSpan(text: 'Fx', style: dzText(50, FontWeight.w700, DzColors.green)),
                ])),
              ],
            ),
            dy: -30,
          ),
        ),

        // Icon disc (centre 540, 880)
        Positioned(left: 540 - 300, top: 880 - 300, width: 600, height: 600, child: _disc()),

        // OFFLINE badge
        Positioned(
          top: 1221,
          left: 0,
          right: 0,
          child: _reveal(
            _aBadge,
            Center(
              child: Container(
                height: 67,
                padding: const EdgeInsets.symmetric(horizontal: 26),
                decoration: BoxDecoration(
                  color: DzColors.red.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(color: DzColors.red.withValues(alpha: 0.38), width: 2),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  AnimatedBuilder(
                    animation: _loop,
                    builder: (_, __) {
                      final v = 0.55 + 0.45 * (0.5 + 0.5 * math.sin(_loop.value * 2 * math.pi * 1.5));
                      return Container(
                        width: 15,
                        height: 15,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: DzColors.red.withValues(alpha: v),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 20),
                  Text('OFFLINE', style: dzText(28, FontWeight.w600, DzColors.red, letterSpacing: 0.6)),
                ]),
              ),
            ),
          ),
        ),

        // Title
        Positioned(
          top: 1325,
          left: 0,
          right: 0,
          child: _reveal(
            _aTitle,
            Text('No internet connection',
                textAlign: TextAlign.center,
                style: dzText(76, FontWeight.w700, Colors.white, height: 1.2, letterSpacing: -0.6)),
          ),
        ),

        // Subtitle
        Positioned(
          top: 1465,
          left: 0,
          right: 0,
          child: _reveal(
            _aSub,
            Text(
              'Check your Wi-Fi or mobile data,\nthen try again. Your saved charts and\ndrawings are safe on this device.',
              textAlign: TextAlign.center,
              style: dzText(37, FontWeight.w400, DzColors.muted, height: 56 / 37),
            ),
          ),
        ),

        // Button
        Positioned(top: 1720, left: 230, width: 620, height: 130, child: _reveal(_aBtn, _button(), dy: 50)),

        // Note
        Positioned(
          top: 1890,
          left: 0,
          right: 0,
          child: _reveal(
            _aNote,
            AnimatedBuilder(
              animation: _loop,
              builder: (_, child) => Opacity(
                opacity: 0.75 + 0.25 * (0.5 + 0.5 * math.sin(_loop.value * 2 * math.pi)),
                child: child,
              ),
              child: Text('Reconnecting automatically...',
                  textAlign: TextAlign.center, style: dzText(31, FontWeight.w400, DzColors.muted)),
            ),
            dy: 20,
          ),
        ),
      ],
    );
  }

  /// Landscape layout on a 2160 x 1080 canvas: icon left, text + button right.
  Widget _canvasLandscape() {
    const double colLeft = 1100, colWidth = 1040;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Logo
        Positioned(
          top: 70,
          left: 0,
          right: 0,
          child: _reveal(
            _aHeader,
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const LogoMark(size: 52),
                const SizedBox(width: 40),
                Text.rich(TextSpan(children: [
                  TextSpan(text: 'Dreza ', style: dzText(50, FontWeight.w700, const Color(0xFFD1D4DC))),
                  TextSpan(text: 'Fx', style: dzText(50, FontWeight.w700, DzColors.green)),
                ])),
              ],
            ),
            dy: -30,
          ),
        ),

        // Icon disc (centre 540, 540)
        Positioned(left: 540 - 300, top: 540 - 300, width: 600, height: 600, child: _disc()),

        // OFFLINE badge
        Positioned(
          top: 250,
          left: colLeft,
          width: colWidth,
          child: _reveal(
            _aBadge,
            Center(
              child: Container(
                height: 67,
                padding: const EdgeInsets.symmetric(horizontal: 26),
                decoration: BoxDecoration(
                  color: DzColors.red.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(color: DzColors.red.withValues(alpha: 0.38), width: 2),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  AnimatedBuilder(
                    animation: _loop,
                    builder: (_, __) {
                      final v = 0.55 + 0.45 * (0.5 + 0.5 * math.sin(_loop.value * 2 * math.pi * 1.5));
                      return Container(
                        width: 15,
                        height: 15,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: DzColors.red.withValues(alpha: v),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 20),
                  Text('OFFLINE', style: dzText(28, FontWeight.w600, DzColors.red, letterSpacing: 0.6)),
                ]),
              ),
            ),
          ),
        ),

        // Title
        Positioned(
          top: 350,
          left: colLeft,
          width: colWidth,
          child: _reveal(
            _aTitle,
            Text('No internet connection',
                textAlign: TextAlign.center,
                style: dzText(76, FontWeight.w700, Colors.white, height: 1.2, letterSpacing: -0.6)),
          ),
        ),

        // Subtitle
        Positioned(
          top: 490,
          left: colLeft,
          width: colWidth,
          child: _reveal(
            _aSub,
            Text(
              'Check your Wi-Fi or mobile data,\nthen try again. Your saved charts and\ndrawings are safe on this device.',
              textAlign: TextAlign.center,
              style: dzText(37, FontWeight.w400, DzColors.muted, height: 56 / 37),
            ),
          ),
        ),

        // Button
        Positioned(
          top: 730,
          left: colLeft + (colWidth - 620) / 2,
          width: 620,
          height: 130,
          child: _reveal(_aBtn, _button(), dy: 50),
        ),

        // Note
        Positioned(
          top: 900,
          left: colLeft,
          width: colWidth,
          child: _reveal(
            _aNote,
            AnimatedBuilder(
              animation: _loop,
              builder: (_, child) => Opacity(
                opacity: 0.75 + 0.25 * (0.5 + 0.5 * math.sin(_loop.value * 2 * math.pi)),
                child: child,
              ),
              child: Text('Reconnecting automatically...',
                  textAlign: TextAlign.center, style: dzText(31, FontWeight.w400, DzColors.muted)),
            ),
            dy: 20,
          ),
        ),
      ],
    );
  }

  Widget _disc() {
    return AnimatedBuilder(
      animation: Listenable.merge([_loop, _aCircle, _aSlash]),
      builder: (_, __) {
        final t = _loop.value;
        final pulse = math.sin(t * 2 * math.pi);
        final float = 7 * math.sin(t * 2 * math.pi + 0.8);
        final appear = _aCircle.value;
        final ripple = t; // 0..1 expanding ring
        return Opacity(
          opacity: appear.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.6 + 0.4 * appear,
            child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
              // expanding ripple
              Transform.scale(
                scale: 1.0 + 0.38 * ripple,
                child: Container(
                  width: 510,
                  height: 510,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: DzColors.green.withValues(alpha: 0.22 * (1 - ripple)),
                      width: 2,
                    ),
                  ),
                ),
              ),
              // static ring
              Transform.scale(
                scale: 1.0 + 0.012 * pulse,
                child: Container(
                  width: 510,
                  height: 510,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: DzColors.green.withValues(alpha: 0.20), width: 2.5),
                  ),
                ),
              ),
              // disc
              Container(
                width: 456,
                height: 456,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: DzColors.disc),
                child: Transform.translate(
                  offset: Offset(0, float),
                  child: CustomPaint(painter: _WifiOffPainter(slash: _aSlash.value.clamp(0.0, 1.0))),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }

  Widget _button() {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.retrying ? null : widget.onRetry,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(65),
            gradient: const LinearGradient(colors: [DzColors.greenDark, Color(0xFF14B37A)]),
            boxShadow: [
              BoxShadow(
                color: DzColors.green.withValues(alpha: 0.30),
                blurRadius: 50,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            RotationTransition(
              turns: _spin,
              child: const Icon(Icons.refresh_rounded, color: Colors.white, size: 66),
            ),
            const SizedBox(width: 30),
            Text('Try again', style: dzText(48, FontWeight.w700, Colors.white)),
          ]),
        ),
      ),
    );
  }
}

/// Wi-Fi glyph with a diagonal slash, drawn in a 456 x 456 box.
class _WifiOffPainter extends CustomPainter {
  final double slash;
  _WifiOffPainter({required this.slash});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, 316);
    final arc = Paint()
      ..color = DzColors.wifi
      ..style = PaintingStyle.stroke
      ..strokeWidth = 30
      ..strokeCap = StrokeCap.round;
    const start = -math.pi / 2 - 0.84;
    const sweep = 1.68;
    for (final r in [45.0, 105.0, 163.0]) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), start, sweep, false, arc);
    }
    canvas.drawCircle(c, 21, Paint()..color = DzColors.wifi);

    const a = Offset(110, 115);
    const b = Offset(346, 351);
    final end = Offset.lerp(a, b, slash)!;
    // gap cut in the glyph, then the red slash on top
    canvas.drawLine(
        a,
        end,
        Paint()
          ..color = DzColors.disc
          ..strokeWidth = 66
          ..strokeCap = StrokeCap.round);
    canvas.drawLine(
        a,
        end,
        Paint()
          ..color = DzColors.red
          ..strokeWidth = 32
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant _WifiOffPainter old) => old.slash != slash;
}

/// Full-bleed background: subtle grid, breathing green glow, faint candles.
class _BackdropPainter extends CustomPainter {
  final double s, ox, oy, gy;
  final Animation<double> t;
  _BackdropPainter({required this.s, required this.ox, required this.oy, required this.gy, required this.t})
      : super(repaint: t);

  static const _candles = <List<double>>[
    // x, wickTop, wickBottom, bodyTop, bodyBottom, green(1)/red(0)
    [60, 1995, 2075, 2038, 2046, 0],
    [132, 2005, 2090, 2040, 2056, 0],
    [204, 1980, 2085, 2020, 2055, 1],
    [276, 1940, 2055, 1992, 2026, 1],
    [348, 1930, 2020, 1960, 1998, 1],
    [420, 1950, 1992, 1978, 1995, 1],
    [492, 1935, 2030, 1990, 2010, 0],
    [564, 1978, 2010, 1996, 2010, 1],
    [636, 1978, 2048, 1996, 2014, 0],
    [708, 1940, 2030, 1985, 2015, 1],
    [780, 1930, 2005, 1958, 1996, 1],
    [852, 1975, 2020, 1990, 2006, 0],
    [924, 1932, 2040, 1965, 2005, 1],
    [996, 1944, 2018, 1968, 1996, 1],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // grid
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
      ..strokeWidth = 1;
    final step = 120 * s;
    for (double x = ox % step; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = oy % step; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    // glow
    final breathe = 0.5 + 0.5 * math.sin(t.value * 2 * math.pi);
    final a = 0.22 + 0.07 * breathe;
    final centre = Offset(ox + 540 * s, oy + gy * s);
    final rad = (620 + 40 * breathe) * s;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(colors: [
          DzColors.green.withValues(alpha: a),
          DzColors.green.withValues(alpha: a * 0.42),
          DzColors.green.withValues(alpha: 0),
        ], stops: const [0, 0.5, 1])
            .createShader(Rect.fromCircle(center: centre, radius: rad)),
    );

    // candles, anchored to the bottom of the screen
    final cx = ox + 540 * s;
    final bottom = size.height;
    double X(double v) => cx + (v - 540) * s;
    double Y(double v) => bottom - (2160 - v) * s;
    for (final c in _candles) {
      final green = c[5] == 1;
      final col = (green ? DzColors.green : DzColors.red).withValues(alpha: green ? 0.15 : 0.17);
      canvas.drawLine(Offset(X(c[0]), Y(c[1])), Offset(X(c[0]), Y(c[2])),
          Paint()..color = col..strokeWidth = 3 * s);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(X(c[0] - 18), Y(c[3]), X(c[0] + 18), Y(c[4])),
          Radius.circular(6 * s),
        ),
        Paint()..color = col,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) =>
      old.s != s || old.ox != ox || old.oy != oy || old.gy != gy;
}
