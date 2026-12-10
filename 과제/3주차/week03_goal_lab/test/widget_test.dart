import 'package:flutter_test/flutter_test.dart';
import 'package:week03_goal_lab/main.dart';

void main() {
  testWidgets('StudyGoal 초기 화면 테스트', (tester) async {
    await tester.pumpWidget(const StudyGoalApp());

    expect(find.text('Week 03 · Study Goal'), findsOneWidget);
    expect(find.text('추가'), findsOneWidget);
    expect(find.text('등록된 학습 목표가 없습니다.'), findsOneWidget);
  });
}
