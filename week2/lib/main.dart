import 'package:flutter/material.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text(
            'flutter VS code 실행 방법과 git허브 계정과 연동하여 잔디 심는 방법을 알아보았습니다',
          ),
        ),
      ),
    );
  }
}
