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
      home: Scaffold(body: SafeArea(child: CafePage())),
    );
  }
}

// 상태가 있는 위젯
class CafePage extends StatefulWidget {
  const CafePage({super.key});

  @override
  State<CafePage> createState() => _CafePageState();
}

class _CafePageState extends State<CafePage> {
  // 선택한 메뉴
  String selectedMenu = '아메리카노';

  // 주문 상태
  String orderStatus = '음료를 선택해 주세요!';

  // 주문 진행 여부
  bool isOrdering = false;

  // 메뉴 목록
  final List<String> menus = ['아메리카노', '카페라떼', '초코라떼'];

  // 비동기 주문 처리 함수
  Future<void> orderCoffee() async {
    if (isOrdering) return;

    // 1. 주문 접수
    setState(() {
      isOrdering = true;
      orderStatus = '주문 접수 완료!';
    });

    // 2초 기다리기
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    // 2. 제조 중
    setState(() {
      orderStatus = '음료 제조 중...';
    });

    // 3초 기다리기
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    // 3. 제조 완료
    setState(() {
      orderStatus = '제조 완료! 음료를 가져가세요!';
      isOrdering = false;
    });
  }

  // 주문 상태에 따라 아이콘 변경
  String getIcon() {
    if (orderStatus == '주문 접수 완료!') {
      return '🧾';
    } else if (orderStatus == '음료 제조 중...') {
      return '🫗';
    } else if (orderStatus == '제조 완료! 음료를 가져가세요!') {
      return '🥤';
    } else {
      return '☕';
    }
  }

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
                '☕ MJ 카페',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 30),

              const Text('메뉴를 선택해 주세요!', style: TextStyle(fontSize: 18)),

              const SizedBox(height: 10),

              // 메뉴 선택
              DropdownButton<String>(
                value: selectedMenu,
                items: menus.map((menu) {
                  return DropdownMenuItem(value: menu, child: Text(menu));
                }).toList(),
                onChanged: isOrdering
                    ? null
                    : (value) {
                        setState(() {
                          selectedMenu = value!;
                        });
                      },
              ),

              const SizedBox(height: 30),

              // 상태 아이콘
              Text(getIcon(), style: const TextStyle(fontSize: 80)),

              const SizedBox(height: 20),

              // 주문 상태 표시
              Text(
                orderStatus,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20),
              ),

              const SizedBox(height: 15),

              Text(
                '선택 메뉴: $selectedMenu',
                style: const TextStyle(fontSize: 16),
              ),

              const SizedBox(height: 30),

              // 주문 버튼
              ElevatedButton(
                onPressed: isOrdering ? null : orderCoffee,
                child: const Text('주문하기'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
