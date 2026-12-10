import 'package:flutter_test/flutter_test.dart';
import 'package:week05_state_lab/main.dart';

void main() {
  testWidgets('초기 화면 확인', (WidgetTester tester) async {
    await tester.pumpWidget(const Week05App());

    expect(find.text('나의 할 일'), findsOneWidget);
    expect(find.text('남은 할 일: 2'), findsOneWidget);
    expect(find.text('완료'), findsNWidgets(2));
  });
}
