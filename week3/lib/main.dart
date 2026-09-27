import 'package:flutter/material.dart';

// 1. 앱의 시작점
void main() {
  runApp(const MyApp());
}

// 2. 메인 앱 위젯
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('첫 번째 플러터 코딩')),
        body: Center(
          child: SingleChildScrollView(
            // 긴 글자가 화면 밖으로 넘어가도 스크롤되도록 설정
            padding: const EdgeInsets.all(20.0), // 화면 가장자리 여백
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center, // 세로 중앙 정렬
              children: [
                // 큰 제목
                const Text(
                  '상태가 없는 위젯',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 20), // 여백
                // 3. 작성하신 긴 설명 글
                const Text(
                  '플러터는 Dart라는 언어를 사용하며 Java, JavaScript, C# 등과 유사해 배우기 쉬운 편이며, '
                  '화면이 한 번 그려지면 내용이 바뀌지 않는 정적인 화면에 사용하는 StatelessWidget (상태가 없는 위젯)과 '
                  '사용자의 터치나 데이터 변경에 따라 화면 내용이 실시간으로 바뀌는 StatefulWidget (상태가 있는 위젯)이 있다. '
                  '자주 쓰는 기본 위젯은 Text(화면에 글자 표시), Container(색상 크기 테두리 등을 지정 가능한 상자), Row(자식 위젯들을 가로로 배열), '
                  'Column(자식 위젯들을 세로로 배열), ElevatedButton(누를 수 있는 입체형 버튼)이 있다.'
                  '이 코드는 버튼을 눌러도 상태가 바뀌지 않는, 단순히 글자와 버튼을 화면에 띄워주는 상태가 없는 위젯 코드이다. '
                  '그래서 버튼을 눌러도 화면 내용이 바뀌진 않는다. 화면 내용이 실시간으로 바뀌려면 상태가 있는 위젯과 setState 함수를 사용하면 된다. ',
                  style: TextStyle(fontSize: 16),
                  textAlign: TextAlign.center, // 글자 가운데 정렬
                ),

                const SizedBox(height: 20), // 여백
                // 4. 클릭 가능한 버튼
                ElevatedButton(
                  onPressed: () {
                    print('버튼이 눌렸습니다!');
                  },
                  child: const Text('클릭하세요'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
