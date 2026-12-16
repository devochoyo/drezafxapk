import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Follow the device: rotates whenever the phone's auto-rotate is on.
  await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0xFF131722),
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF131722),
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  runApp(const DrezaFxApp());
}

class DrezaFxApp extends StatelessWidget {
  const DrezaFxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DrezaFx',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'Inter',
        scaffoldBackgroundColor: const Color(0xFF131722),
        colorScheme: const ColorScheme.dark(primary: Color(0xFF10B981)),
        useMaterial3: true,
      ),
      home: const AppScreen(),
    );
  }
}
