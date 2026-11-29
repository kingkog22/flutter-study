import 'dart:math';

import 'package:flutter/material.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: GamePage(),
    );
  }
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  final List<String> choices = ['✊', '✌️', '✋'];

  String player = '❔';
  String computer = '❔';
  String result = '가위바위보를 시작하세요!';

  int win = 0;
  int draw = 0;
  int lose = 0;

  Color resultColor = const Color(0xFF7961B5);

  // 가위바위보 게임 진행
  void playGame(int index) {
    int random = Random().nextInt(3);

    setState(() {
      player = choices[index];
      computer = choices[random];

      if (index == random) {
        result = '🤝 무승부!';
        resultColor = Colors.orange;
        draw++;
      } else if ((index == 0 && random == 1) ||
          (index == 1 && random == 2) ||
          (index == 2 && random == 0)) {
        result = '🎉 이겼어요!';
        resultColor = Colors.green;
        win++;
      } else {
        result = '🥲 졌어요!';
        resultColor = Colors.pink;
        lose++;
      }
    });
  }

  // 게임 기록 초기화
  void resetGame() {
    setState(() {
      win = 0;
      draw = 0;
      lose = 0;

      player = '❔';
      computer = '❔';
      result = '가위바위보를 시작하세요!';
      resultColor = const Color(0xFF7961B5);
    });
  }

  // 승리, 무승부, 패배 기록 카드
  Widget scoreCard(String title, int score, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(5),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Text(title),
            const SizedBox(height: 8),
            Text(
              '$score',
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  // 가위바위보 선택 버튼
  Widget gameButton(int index, String name) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: ElevatedButton(
          onPressed: () => playGame(index),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFDDD2FA),
            foregroundColor: const Color(0xFF66518F),
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: Column(
            children: [
              Text(choices[index], style: const TextStyle(fontSize: 35)),
              const SizedBox(height: 5),
              Text(name),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F0FF),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),
              child: Column(
                children: [
                  const Text(
                    'Rock Paper Scissors!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF7961B5),
                    ),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    '컴퓨터와 가위바위보 대결!',
                    style: TextStyle(color: Color(0xFF9989BB)),
                  ),

                  const SizedBox(height: 30),

                  // 승패 기록
                  Row(
                    children: [
                      scoreCard('승리', win, const Color(0xFFDDF3E8)),
                      scoreCard('무승부', draw, const Color(0xFFFFF1D4)),
                      scoreCard('패배', lose, const Color(0xFFFADFE8)),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // 대결 결과 화면
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Column(
                              children: [
                                const Text('나'),
                                const SizedBox(height: 10),
                                Text(
                                  player,
                                  style: const TextStyle(fontSize: 55),
                                ),
                              ],
                            ),

                            const Text(
                              'VS',
                              style: TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFA99BC9),
                              ),
                            ),

                            Column(
                              children: [
                                const Text('컴퓨터'),
                                const SizedBox(height: 10),
                                Text(
                                  computer,
                                  style: const TextStyle(fontSize: 55),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 25),

                        Text(
                          result,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: resultColor,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  // 가위바위보 선택
                  Row(
                    children: [
                      gameButton(0, '바위'),
                      gameButton(1, '가위'),
                      gameButton(2, '보'),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // 기록 초기화 버튼
                  OutlinedButton.icon(
                    onPressed: resetGame,
                    icon: const Icon(Icons.refresh),
                    label: const Text('기록 초기화'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
