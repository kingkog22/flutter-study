import 'package:flutter/material.dart';

void main() {
  runApp(const MainApp());
}

// 기존 MainApp 구조 유지
class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: SafeArea(child: PetPage())),
    );
  }
}

// 상태가 있는 위젯
class PetPage extends StatefulWidget {
  const PetPage({super.key});

  @override
  State<PetPage> createState() => _PetPageState();
}

class _PetPageState extends State<PetPage> {
  // 1. 캐릭터 상태 변수
  int hunger = 60; // 포만감
  int happy = 50; // 행복도
  int energy = 70; // 체력

  String message = '나랑 놀아줘!';

  // 2. 밥 주기
  void feedPet() {
    setState(() {
      hunger = (hunger + 20).clamp(0, 100);
      message = '냠냠! 맛있어!';
    });
  }

  // 3. 놀아주기
  void playPet() {
    setState(() {
      happy = (happy + 20).clamp(0, 100);
      hunger = (hunger - 10).clamp(0, 100);
      energy = (energy - 10).clamp(0, 100);
      message = '너무 재밌어!';
    });
  }

  // 4. 재우기
  void sleepPet() {
    setState(() {
      energy = (energy + 30).clamp(0, 100);
      message = '푹 잤어!';
    });
  }

  // 5. 처음부터 다시 시작
  void resetPet() {
    setState(() {
      hunger = 60;
      happy = 50;
      energy = 70;
      message = '나랑 놀아줘!';
    });
  }

  // 6. 상태에 따라 표정 변경
  String getFace() {
    if (energy <= 20) {
      return '😴';
    } else if (hunger <= 20) {
      return '🥺';
    } else if (happy >= 80) {
      return '😆';
    } else {
      return '🐱';
    }
  }

  // 7. 상태 표시 바
  Widget statusBar(String title, int value, Color color) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(title), Text('$value / 100')],
        ),
        const SizedBox(height: 5),

        LinearProgressIndicator(
          value: value / 100,
          minHeight: 12,
          color: color,
          backgroundColor: Colors.grey.shade200,
        ),

        const SizedBox(height: 20),
      ],
    );
  }

  // 8. 화면 구성
  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                '몽실이 키우기',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 30),

              // 캐릭터 표정
              Text(getFace(), style: const TextStyle(fontSize: 100)),

              const Text('몽실이', style: TextStyle(fontSize: 24)),

              const SizedBox(height: 10),

              Text(message, style: const TextStyle(fontSize: 18)),

              const SizedBox(height: 30),

              // 상태 표시
              statusBar('포만감', hunger, Colors.orange),
              statusBar('행복도', happy, Colors.pink),
              statusBar('체력', energy, Colors.blue),

              const SizedBox(height: 20),

              // 행동 버튼
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: feedPet,
                    child: const Text('🍎 밥 주기'),
                  ),

                  ElevatedButton(
                    onPressed: playPet,
                    child: const Text('🎾 놀아주기'),
                  ),

                  ElevatedButton(
                    onPressed: sleepPet,
                    child: const Text('💤 재우기'),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              OutlinedButton(onPressed: resetPet, child: const Text('다시 시작')),
            ],
          ),
        ),
      ),
    );
  }
}
