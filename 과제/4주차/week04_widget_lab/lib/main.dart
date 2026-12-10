import 'package:flutter/material.dart';

void main() {
  runApp(const ProfileApp());
}

class ProfileApp extends StatelessWidget {
  const ProfileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const ProfilePage(),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F6),
      appBar: AppBar(
        title: const Text('Week 04 · Profile'),
        backgroundColor: const Color(0xFFD8EBE6),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // AC1: 프로필 머리말
          Row(
            children: [
              const CircleAvatar(
                radius: 35,
                backgroundColor: Color(0xFFCDE5DD),
                child: Icon(Icons.person, size: 42, color: Colors.teal),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '플러터 학생',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      '컴퓨터소프트웨어과',
                      style: TextStyle(fontSize: 15, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 28),

          // AC2: 정보 카드 세 개
          const Text(
            '나의 정보',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          infoCard(Icons.code, '관심 분야', 'UI/UX · 프론트엔드 개발'),
          infoCard(Icons.flag_outlined, '이번 주 목표', 'Flutter 위젯의 종류와 사용법 이해하기'),
          infoCard(Icons.mail_outline, '연락 방법', '학교 이메일'),

          const SizedBox(height: 24),

          // AC3: 버튼과 완료 알림
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            onPressed: () {
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('프로필을 확인했습니다')));
            },
            child: const Text('프로필 확인', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }

  // 정보 카드 공통 위젯
  Widget infoCard(IconData icon, String title, String content) {
    return Card(
      color: Colors.white,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(icon, size: 30, color: Colors.teal),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(content, style: const TextStyle(fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
