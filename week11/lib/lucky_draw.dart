import 'dart:math';

import 'package:flutter/material.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const LuckyGame(),
    );
  }
}

class LuckyGame extends StatefulWidget {
  const LuckyGame({super.key});

  @override
  State<LuckyGame> createState() => _LuckyGameState();
}

class _LuckyGameState extends State<LuckyGame> {
  final List<String> messages = [
    '오늘은 행운이 가득한 날!',
    '좋은 소식이 찾아올 거예요!',
    '맛있는 걸 먹게 될 행운!',
    '작은 행복이 기다리고 있어요!',
    '오늘의 주인공은 바로 당신!',
  ];

  final List<String> emojis = ['🍀', '🌈', '🍰', '💖', '✨'];

  String result = '오늘의 행운을 뽑아보세요!';
  String emoji = '🎁';

  void pickLucky() {
    int index = Random().nextInt(messages.length);

    setState(() {
      result = messages[index];
      emoji = emojis[index];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF4F8),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '🍀 행운의 뽑기 🍀',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: Color(0xFFD76B9A),
              ),
            ),

            const SizedBox(height: 35),

            Container(
              width: 300,
              height: 240,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(color: Colors.pink.shade100, blurRadius: 15),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 75)),
                  const SizedBox(height: 20),
                  Text(
                    result,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFB85F86),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 35),

            ElevatedButton(
              onPressed: pickLucky,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF5A9C4),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 45,
                  vertical: 18,
                ),
              ),
              child: const Text('행운 뽑기 ✨', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}
