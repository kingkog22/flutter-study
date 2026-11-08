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
      title: '오늘 뭐 먹지?',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: const Color(0xFFFFF8EC),
      ),
      home: const RoulettePage(),
    );
  }
}

class RoulettePage extends StatefulWidget {
  const RoulettePage({super.key});

  @override
  State<RoulettePage> createState() => _RoulettePageState();
}

class _RoulettePageState extends State<RoulettePage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  final Random _random = Random();

  final Map<String, List<String>> menus = {
    '전체': [
      '김치찌개',
      '돈까스',
      '초밥',
      '파스타',
      '떡볶이',
      '마라탕',
      '제육볶음',
      '햄버거',
      '냉면',
      '쌀국수',
      '비빔밥',
      '라멘',
    ],
    '한식': ['김치찌개', '제육볶음', '비빔밥', '된장찌개', '불고기', '순두부찌개', '냉면', '국밥'],
    '중식': ['짜장면', '짬뽕', '마라탕', '탕수육', '마파두부', '볶음밥', '양꼬치', '마라샹궈'],
    '일식': ['초밥', '돈까스', '라멘', '우동', '규동', '소바', '카레', '덮밥'],
    '양식': ['파스타', '햄버거', '피자', '스테이크', '리조또', '샌드위치', '필라프', '샐러드'],
    '분식': ['떡볶이', '김밥', '라볶이', '순대', '튀김', '쫄면', '라면', '어묵'],
  };

  final List<Color> wheelColors = const [
    Color(0xFFFFB7A5),
    Color(0xFFFFD58B),
    Color(0xFFAED9C5),
    Color(0xFFB8C9F2),
    Color(0xFFE7B9DC),
    Color(0xFFF5D88E),
    Color(0xFFB7DCE7),
    Color(0xFFF2B9A8),
    Color(0xFFC8D9A5),
    Color(0xFFD4C1F0),
    Color(0xFFFFC9D5),
    Color(0xFFAED9D5),
  ];

  String selectedCategory = '전체';
  String? result;
  String? pendingWinner;

  final Set<String> favorites = {};

  double startRotation = 0;
  double endRotation = 0;

  bool get isSpinning => _controller.isAnimating;

  List<String> get currentMenus => menus[selectedCategory]!;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4500),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          result = pendingWinner;
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void spinRoulette() {
    if (isSpinning) return;

    final selectedMenus = currentMenus;
    final winnerIndex = _random.nextInt(selectedMenus.length);

    pendingWinner = selectedMenus[winnerIndex];

    final sliceAngle = 2 * pi / selectedMenus.length;

    // 당첨 메뉴가 룰렛의 위쪽 화살표를 향하도록 계산
    final desiredRotation =
        (2 * pi - (winnerIndex + 0.5) * sliceAngle) % (2 * pi);

    startRotation = endRotation;
    final currentRotation = startRotation % (2 * pi);

    double difference = desiredRotation - currentRotation;

    if (difference < 0) {
      difference += 2 * pi;
    }

    // 최소 5바퀴 이상 회전
    endRotation = startRotation + (2 * pi * 5) + difference;

    setState(() {
      result = null;
    });

    _controller.forward(from: 0);
  }

  void changeCategory(String category) {
    if (isSpinning) return;

    setState(() {
      selectedCategory = category;
      result = null;
      startRotation = 0;
      endRotation = 0;
    });
  }

  void toggleFavorite(String menu) {
    setState(() {
      if (favorites.contains(menu)) {
        favorites.remove(menu);
      } else {
        favorites.add(menu);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 30),
          child: Column(
            children: [
              // 상단 타이틀
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE5B9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.restaurant_menu_rounded,
                      color: Color(0xFFB97835),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '오늘 뭐 먹지?',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF594333),
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        '오늘의 점심 메뉴를 골라봐!',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF9B826E),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // 안내 문구
              const Text(
                '오늘의 메뉴를 뽑아볼까요?',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF594333),
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                '먹고 싶은 종류를 선택하고 룰렛을 돌려보세요!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Color(0xFF9B826E)),
              ),

              const SizedBox(height: 23),

              // 카테고리 선택
              Wrap(
                spacing: 8,
                runSpacing: 9,
                alignment: WrapAlignment.center,
                children: menus.keys.map((category) {
                  final isSelected = selectedCategory == category;

                  return ChoiceChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (_) => changeCategory(category),
                    selectedColor: const Color(0xFFFFCF8B),
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: isSelected
                          ? const Color(0xFFFFCF8B)
                          : const Color(0xFFF0E4D5),
                    ),
                    labelStyle: TextStyle(
                      color: const Color(0xFF71553D),
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                    showCheckmark: false,
                  );
                }).toList(),
              ),

              const SizedBox(height: 30),

              // 룰렛 영역
              SizedBox(
                width: 330,
                height: 350,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // 룰렛 그림자
                    Positioned(
                      bottom: 2,
                      child: Container(
                        width: 290,
                        height: 290,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF9C7854)
                                  .withValues(alpha: 0.18),
                              blurRadius: 18,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // 룰렛 회전
                    Positioned(
                      top: 25,
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          final progress = Curves.easeOutCubic.transform(
                            _controller.value,
                          );

                          final angle =
                              startRotation +
                              (endRotation - startRotation) * progress;

                          return Transform.rotate(angle: angle, child: child);
                        },
                        child: CustomPaint(
                          size: const Size(300, 300),
                          painter: RoulettePainter(
                            menus: currentMenus,
                            colors: wheelColors,
                          ),
                        ),
                      ),
                    ),

                    // 위쪽 화살표
                    Positioned(
                      top: 5,
                      child: Icon(
                        Icons.arrow_drop_down_rounded,
                        size: 65,
                        color: const Color(0xFF815333),
                        shadows: [
                          Shadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 5,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                    ),

                    // 룰렛 가운데 장식
                    Positioned(
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8EC),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFB97835),
                            width: 4,
                          ),
                        ),
                        child: const Icon(
                          Icons.restaurant,
                          color: Color(0xFFB97835),
                          size: 23,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 15),

              // 룰렛 돌리기 버튼
              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton(
                  onPressed: isSpinning ? null : spinRoulette,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFB95E),
                    disabledBackgroundColor: const Color(0xFFEBCB9E),
                    foregroundColor: const Color(0xFF60452E),
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.casino_rounded, size: 24),
                      const SizedBox(width: 9),
                      Text(
                        isSpinning ? '메뉴 고르는 중...' : '룰렛 돌리기!',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // 결과 카드
              if (result != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEAC9),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFFFD18D)),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        '🎉 오늘의 점심 메뉴는!',
                        style: TextStyle(
                          fontSize: 15,
                          color: Color(0xFF946A3F),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        result!,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF754B2C),
                        ),
                      ),
                      const SizedBox(height: 15),
                      OutlinedButton.icon(
                        onPressed: () => toggleFavorite(result!),
                        icon: Icon(
                          favorites.contains(result!)
                              ? Icons.favorite
                              : Icons.favorite_border,
                        ),
                        label: Text(
                          favorites.contains(result!) ? '즐겨찾기 해제' : '즐겨찾기에 추가',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFB56A55),
                          side: const BorderSide(color: Color(0xFFDCA58B)),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 25),

              // 즐겨찾기 영역
              if (favorites.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFF0E4D5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.favorite,
                            color: Color(0xFFE88D8D),
                            size: 20,
                          ),
                          SizedBox(width: 7),
                          Text(
                            '내가 좋아하는 메뉴',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF594333),
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: favorites.map((menu) {
                          return Chip(
                            label: Text(menu),
                            backgroundColor: const Color(0xFFFFF1E9),
                            deleteIcon: const Icon(Icons.close, size: 16),
                            onDeleted: () => toggleFavorite(menu),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 15),

              const Text(
                '맛있는 점심시간 보내세요! 🍚',
                style: TextStyle(fontSize: 12, color: Color(0xFFAD9480)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 룰렛 직접 그리기
class RoulettePainter extends CustomPainter {
  final List<String> menus;
  final List<Color> colors;

  RoulettePainter({required this.menus, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 5;

    final rect = Rect.fromCircle(center: center, radius: radius);

    final sliceAngle = 2 * pi / menus.length;

    for (int i = 0; i < menus.length; i++) {
      final startAngle = -pi / 2 + i * sliceAngle;

      final paint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.fill;

      // 룰렛 조각
      canvas.drawArc(rect, startAngle, sliceAngle, true, paint);

      // 조각 경계선
      final borderPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;

      canvas.drawArc(rect, startAngle, sliceAngle, true, borderPaint);

      // 메뉴 이름
      final textAngle = startAngle + sliceAngle / 2;
      final textRadius = radius * 0.64;

      final textX = center.dx + cos(textAngle) * textRadius;
      final textY = center.dy + sin(textAngle) * textRadius;

      final textPainter = TextPainter(
        text: TextSpan(
          text: menus[i],
          style: const TextStyle(
            color: Color(0xFF594333),
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      );

      textPainter.layout(maxWidth: 75);

      textPainter.paint(
        canvas,
        Offset(textX - textPainter.width / 2, textY - textPainter.height / 2),
      );
    }

    // 바깥 테두리
    final outerBorder = Paint()
      ..color = const Color(0xFFB97835)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;

    canvas.drawCircle(center, radius, outerBorder);
  }

  @override
  bool shouldRepaint(covariant RoulettePainter oldDelegate) {
    return oldDelegate.menus != menus || oldDelegate.colors != colors;
  }
}
