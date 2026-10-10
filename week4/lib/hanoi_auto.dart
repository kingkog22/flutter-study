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
      home: HanoiGame(),
    );
  }
}

class HanoiGame extends StatefulWidget {
  const HanoiGame({super.key});

  @override
  State<HanoiGame> createState() => _HanoiGameState();
}

class _HanoiGameState extends State<HanoiGame> {
  List<List<int>> towers = [
    [3, 2, 1],
    [],
    [],
  ];

  int moves = 0;
  bool isMoving = false;

  // 하노이의 탑 재귀함수
  Future<void> hanoi(int n, int from, int to, int temp) async {
    if (n == 0) return;

    await hanoi(n - 1, from, temp, to);

    // 원판 하나 이동
    setState(() {
      int disk = towers[from].removeLast();
      towers[to].add(disk);
      moves++;
    });

    // 1초 기다리기
    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;

    await hanoi(n - 1, temp, to, from);
  }

  // 자동 이동 시작
  Future<void> startGame() async {
    if (isMoving) return;

    setState(() {
      isMoving = true;
      towers = [
        [3, 2, 1],
        [],
        [],
      ];
      moves = 0;
    });

    await hanoi(3, 0, 2, 1);

    if (!mounted) return;

    setState(() {
      isMoving = false;
    });
  }

  // 기둥과 원판 화면
  Widget buildTower(int index) {
    return Container(
      width: 100,
      height: 200,
      color: Colors.grey.shade100,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          for (int disk in towers[index].reversed)
            Container(
              width: disk * 20.0 + 25,
              height: 30,
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.blue,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          Container(height: 10, color: Colors.brown),
          Text(['A', 'B', 'C'][index], style: const TextStyle(fontSize: 20)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('하노이의 탑 자동 이동'),
        backgroundColor: Colors.blue.shade200,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('하노이의 탑', style: TextStyle(fontSize: 25)),
            const SizedBox(height: 20),

            Text('이동 횟수: $moves', style: const TextStyle(fontSize: 22)),

            const SizedBox(height: 30),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  buildTower(0),
                  const SizedBox(width: 10),
                  buildTower(1),
                  const SizedBox(width: 10),
                  buildTower(2),
                ],
              ),
            ),

            const SizedBox(height: 30),

            ElevatedButton(
              onPressed: isMoving ? null : startGame,
              child: const Text('자동 이동 시작'),
            ),
          ],
        ),
      ),
    );
  }
}
