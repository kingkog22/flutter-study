import 'package:flutter_test/flutter_test.dart';
import 'package:week04_widget_lab/main.dart';

void main() {
  testWidgets('프로필 화면 표시 테스트', (WidgetTester tester) async {
    await tester.pumpWidget(const ProfileApp());

    expect(find.text('Week 04 · Profile'), findsOneWidget);
    expect(find.text('플러터 학생'), findsOneWidget);
    expect(find.text('컴퓨터소프트웨어과'), findsOneWidget);
  });
}
