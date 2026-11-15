import 'dart:async';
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
      title: '메모리 팡팡!',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFFF4F7),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFF5A9C4)),
      ),
      home: const MemoryGame(),
    );
  }
}

class MemoryGame extends StatefulWidget {
  const MemoryGame({super.key});

  @override
  State<MemoryGame> createState() => _MemoryGameState();
}

class _MemoryGameState extends State<MemoryGame> {
  // 카드 그림 8종류
  final List<String> pictures = ['🍓', '🐰', '🐻', '🍒', '🌸', '🧁', '⭐', '🍑'];

  List<String> cards = [];
  List<bool> matched = [];

  int? firstIndex;
  int? secondIndex;

  int attempts = 0;
  int matchedPairs = 0;
  int seconds = 0;

  bool isChecking = false;
  bool gameFinished = false;

  Timer? gameTimer;
  Timer? flipTimer;

  int gameVersion = 0;

  @override
  void initState() {
    super.initState();
    resetGame();
  }

  // 게임 초기화
  void resetGame() {
    gameTimer?.cancel();
    flipTimer?.cancel();

    gameVersion++;

    final newCards = [...pictures, ...pictures];
    newCards.shuffle(Random());

    setState(() {
      cards = newCards;
      matched = List.filled(16, false);

      firstIndex = null;
      secondIndex = null;

      attempts = 0;
      matchedPairs = 0;
      seconds = 0;

      isChecking = false;
      gameFinished = false;
    });

    // 1초마다 타이머 증가
    gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || gameFinished) {
        timer.cancel();
        return;
      }

      setState(() {
        seconds++;
      });
    });
  }

  // 시간을 00:00 형식으로 변환
  String formatTime(int value) {
    final minutes = (value ~/ 60).toString().padLeft(2, '0');

    final secs = (value % 60).toString().padLeft(2, '0');

    return '$minutes:$secs';
  }

  // 카드 터치
  void onCardTap(int index) {
    if (gameFinished ||
        isChecking ||
        matched[index] ||
        firstIndex == index ||
        secondIndex == index) {
      return;
    }

    setState(() {
      if (firstIndex == null) {
        firstIndex = index;
      } else {
        secondIndex = index;
        attempts++;
        isChecking = true;
      }
    });

    if (secondIndex != null) {
      checkCards();
    }
  }

  // 두 카드의 그림 비교
  void checkCards() {
    final first = firstIndex!;
    final second = secondIndex!;

    final version = gameVersion;

    if (cards[first] == cards[second]) {
      // 같은 그림이면 열린 상태 유지
      setState(() {
        matched[first] = true;
        matched[second] = true;

        matchedPairs++;

        firstIndex = null;
        secondIndex = null;
        isChecking = false;
      });

      // 8쌍 모두 찾으면 게임 클리어
      if (matchedPairs == 8) {
        gameTimer?.cancel();

        setState(() {
          gameFinished = true;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && version == gameVersion) {
            showResultDialog();
          }
        });
      }
    } else {
      // 다른 그림이면 0.9초 뒤 다시 뒤집기
      flipTimer = Timer(const Duration(milliseconds: 900), () {
        if (!mounted || version != gameVersion) {
          return;
        }

        setState(() {
          firstIndex = null;
          secondIndex = null;
          isChecking = false;
        });
      });
    }
  }

  // 카드 앞면 표시 여부
  bool isFaceUp(int index) {
    return matched[index] || firstIndex == index || secondIndex == index;
  }

  // 게임 결과 팝업
  void showResultDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFFF8FB),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          title: const Column(
            children: [
              Text('🎉', style: TextStyle(fontSize: 54)),
              SizedBox(height: 10),
              Text(
                '게임 클리어!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFB85F86),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '모든 카드의 짝을 찾았어요! 💕',
                style: TextStyle(color: Color(0xFF9B7183)),
              ),
              const SizedBox(height: 20),
              Text(
                '⏱️ 걸린 시간: ${formatTime(seconds)}',
                style: const TextStyle(fontSize: 17),
              ),
              const SizedBox(height: 8),
              Text(
                '👆 시도 횟수: $attempts번',
                style: const TextStyle(fontSize: 17),
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                resetGame();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF5A9C4),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 14,
                ),
              ),
              child: const Text('다시 하기 💗'),
            ),
          ],
        );
      },
    );
  }

  // 상단 기록 표시 카드
  Widget infoCard(String emoji, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.pink.withValues(alpha: 0.07),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 23)),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFFB85F86),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Color(0xFFAD8798)),
            ),
          ],
        ),
      ),
    );
  }

  // 카드 디자인 및 뒤집기 애니메이션
  Widget buildCard(int index) {
    final faceUp = isFaceUp(index);

    return GestureDetector(
      onTap: () => onCardTap(index),
      child: TweenAnimationBuilder<double>(
        key: ValueKey('$gameVersion-$index'),
        tween: Tween<double>(begin: 0, end: faceUp ? 1 : 0),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeInOut,
        builder: (context, value, child) {
          final angle = value * pi;
          final showFront = value >= 0.5;

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: Container(
              decoration: BoxDecoration(
                color: showFront ? Colors.white : const Color(0xFFF5B4CE),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: showFront
                      ? const Color(0xFFF8D4E2)
                      : const Color(0xFFEFA2BE),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.pink.withValues(alpha: 0.09),
                    blurRadius: 5,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()..rotateY(showFront ? pi : 0),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    showFront ? cards[index] : '♥',
                    style: TextStyle(
                      fontSize: 38,
                      color: showFront ? null : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 화면이 작아도 스크롤 가능
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const SizedBox(height: 15),

                        // 게임 제목
                        const Text(
                          'Memory POP! 💗',
                          style: TextStyle(
                            fontSize: 29,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFB85F86),
                          ),
                        ),

                        const SizedBox(height: 7),

                        const Text(
                          '같은 그림의 카드를 찾아보세요!',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFFAD8798),
                          ),
                        ),

                        const SizedBox(height: 25),

                        // 기록 표시
                        Row(
                          children: [
                            infoCard('⏱️', formatTime(seconds), '플레이 시간'),
                            const SizedBox(width: 10),
                            infoCard('👆', '$attempts번', '시도 횟수'),
                            const SizedBox(width: 10),
                            infoCard('💖', '$matchedPairs / 8', '찾은 짝'),
                          ],
                        ),

                        const SizedBox(height: 30),

                        // 4 x 4 카드 게임판
                        // 정사각형 비율로 수정
                        AspectRatio(
                          aspectRatio: 1,
                          child: GridView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 4,
                                  crossAxisSpacing: 9,
                                  mainAxisSpacing: 9,
                                  childAspectRatio: 1.0,
                                ),
                            itemCount: 16,
                            itemBuilder: (context, index) {
                              return buildCard(index);
                            },
                          ),
                        ),

                        const SizedBox(height: 30),

                        // 다시 시작 버튼
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton.icon(
                            onPressed: resetGame,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text(
                              '다시 시작하기',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF5A9C4),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(17),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    gameTimer?.cancel();
    flipTimer?.cancel();
    super.dispose();
  }
}
