import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Color(0xFFF3EEFF),
        body: Center(
          child: Text(
            '나의 첫 Flutter 앱!\n'
            '2주차 수업 과제\n'
            'Hello, Flutter!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFF7961B5),
            ),
          ),
        ),
      ),
    );
  }
}
