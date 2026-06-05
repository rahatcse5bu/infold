import 'package:flutter/material.dart';

import 'screens/menu_screen.dart';

void main() => runApp(const InfoldApp());

class InfoldApp extends StatelessWidget {
  const InfoldApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Infold',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0c0f1a),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF7b6cff),
          secondary: Color(0xFF53e0c8),
          surface: Color(0xFF0c0f1a),
        ),
        fontFamily: 'monospace',
      ),
      home: const MenuScreen(),
    );
  }
}
