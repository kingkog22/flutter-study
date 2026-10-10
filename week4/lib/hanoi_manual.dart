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

  int? selected;
  int moves = 0;

  void moveDisk(int index) {
    setState(() {
      // 첫 번째 기둥 선택
      if (selected == null) {
        if (towers[index].isNotEmpty) {
          selected = index;
        }
        return;
      }

      // 같은 기둥을 누르면 선택 취소
      if (selected == index) {
        selected = null;
        return;
      }

      int disk = towers[selected!].last;

      // 이동할 수 있는지 확인
      if (towers[index].isEmpty || towers[index].last > disk) {
        towers[selected!].removeLast();
        towers[index].add(disk);
        moves++;
      }

      selected = null;
    });

    // 성공 확인
    if (towers[2].length == 3) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('성공!'),
          content: Text('$moves번 만에 성공했어요!'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                resetGame();
              },
              child: const Text('다시 시작'),
            ),
          ],
        ),
      );
    }
  }

  void resetGame() {
    setState(() {
      towers = [
        [3, 2, 1],
        [],
        [],
      ];
      selected = null;
      moves = 0;
    });
  }

  Widget buildTower(int index) {
    return GestureDetector(
      onTap: () => moveDisk(index),
      child: Container(
        width: 110,
        height: 220,
        color: selected == index
            ? Colors.yellow.shade100
            : Colors.grey.shade100,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            for (int disk in towers[index].reversed)
              Container(
                width: disk * 25.0 + 25,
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('하노이의 탑'),
        backgroundColor: Colors.blue.shade200,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('원판을 C 기둥으로 모두 옮기세요!', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 20),
            Text('이동 횟수: $moves', style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 30),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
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
            ElevatedButton(onPressed: resetGame, child: const Text('다시 시작')),
          ],
        ),
      ),
    );
  }
}
