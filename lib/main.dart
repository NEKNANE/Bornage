import 'package:flutter/material.dart';

import 'screens/liste_screen.dart';

void main() => runApp(const BornageApp());

class BornageApp extends StatelessWidget {
  const BornageApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bornage',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1B5E20),
        useMaterial3: true,
      ),
      home: const ListeScreen(),
    );
  }
}
