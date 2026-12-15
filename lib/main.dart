import 'package:flutter/material.dart';

import 'core/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CekJalanApp());
}

class CekJalanApp extends StatelessWidget {
  const CekJalanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CekJalan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const Scaffold(
        body: Center(
          child: Text('CekJalan — Setup Proyek Siap'),
        ),
      ),
    );
  }
}
