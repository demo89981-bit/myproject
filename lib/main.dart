import 'package:flutter/material.dart';

import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const SmartNotesApp());
}

class SmartNotesApp extends StatefulWidget {
  const SmartNotesApp({super.key});

  static _SmartNotesAppState of(BuildContext context) =>
      context.findAncestorStateOfType<_SmartNotesAppState>()!;

  @override
  State<SmartNotesApp> createState() => _SmartNotesAppState();
}

class _SmartNotesAppState extends State<SmartNotesApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void toggleTheme(bool isDark) {
    setState(() {
      _themeMode =
      isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  bool get isDarkMode =>
      _themeMode == ThemeMode.dark;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Notes+',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: _themeMode,
      home: const SplashScreen(),
    );
  }
}