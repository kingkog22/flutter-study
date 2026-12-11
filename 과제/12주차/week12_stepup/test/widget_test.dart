import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:week10_stepup/main.dart';

// ==================================================
// 1. 테스트에 사용하는 공통 Key
// ==================================================

const Key navHome = Key('navHome');
const Key navSchedule = Key('navSchedule');
const Key navStudy = Key('navStudy');
const Key navMy = Key('navMy');

const Key subjectNameField = Key('subjectNameField');
const Key registerSubjectButton = Key('registerSubjectButton');
const Key subjectCount = Key('subjectCount');

const Key scheduleDropdown = Key('scheduleSubjectDropdown');
const Key studyDropdown = Key('studySubjectDropdown');

// ==================================================
// 2. 공통 테스트 함수
// ==================================================

// 앱 최초 실행
Future<void> launchApp(WidgetTester tester) async {
  await tester.pumpWidget(const MyApp());
  await tester.pumpAndSettle();
}

// 하단 메뉴 이동
Future<void> moveTo(WidgetTester tester, Key navigationKey) async {
  await tester.tap(find.byKey(navigationKey));
  await tester.pumpAndSettle();
}

// 과목 입력 및 등록
Future<void> registerSubject(WidgetTester tester, String name) async {
  await tester.enterText(find.byKey(subjectNameField), name);

  await tester.ensureVisible(find.byKey(registerSubjectButton));

  await tester.tap(find.byKey(registerSubjectButton));

  await tester.pumpAndSettle();
}

// 등록된 과목 개수 확인
void expectSubjectCount(WidgetTester tester, int count) {
  final Text countText = tester.widget<Text>(find.byKey(subjectCount));

  expect(countText.data, '$count개');
}

// 입력창의 현재 문자열 확인
String getInputText(WidgetTester tester) {
  final TextField field = tester.widget<TextField>(
    find.byKey(subjectNameField),
  );

  return field.controller!.text;
}

// 드롭다운 위젯 가져오기
DropdownButton<String> getDropdown(WidgetTester tester, Key dropdownKey) {
  return tester.widget<DropdownButton<String>>(find.byKey(dropdownKey));
}

// 드롭다운에 포함된 과목명 확인
List<String> getDropdownNames(WidgetTester tester, Key dropdownKey) {
  final DropdownButton<String> dropdown = getDropdown(tester, dropdownKey);

  return dropdown.items!.map((item) => (item.child as Text).data!).toList();
}

// 드롭다운에서 과목 선택
Future<void> selectSubject(
  WidgetTester tester,
  Key dropdownKey,
  String name,
) async {
  await tester.ensureVisible(find.byKey(dropdownKey));

  await tester.tap(find.byKey(dropdownKey));

  await tester.pumpAndSettle();

  await tester.tap(find.text(name).hitTestable().last);

  await tester.pumpAndSettle();
}

// 현재 선택된 과목명 확인
String? getSelectedSubjectName(WidgetTester tester, Key dropdownKey) {
  final DropdownButton<String> dropdown = getDropdown(tester, dropdownKey);

  if (dropdown.value == null) {
    return null;
  }

  final DropdownMenuItem<String> selectedItem = dropdown.items!.singleWhere(
    (item) => item.value == dropdown.value,
  );

  return (selectedItem.child as Text).data;
}

// ==================================================
// 3. AC01~AC12 위젯 테스트
// ==================================================

void main() {
  group('StepUp 10주차 인수 조건 테스트', () {
    // ----------------------------------------------
    // AC01. 최초 실행 화면 확인
    // FR01
    // ----------------------------------------------

    testWidgets('AC01 - 최초 실행 시 홈 화면 표시', (WidgetTester tester) async {
      // Arrange
      await launchApp(tester);

      // Act
      final NavigationBar navigationBar = tester.widget<NavigationBar>(
        find.byKey(const Key('mainNavigationBar')),
      );

      // Assert
      expect(find.byKey(const Key('homePageTitle')), findsOneWidget);

      expect(find.text('대학생 맞춤형 통합 학습 관리'), findsOneWidget);

      expect(find.text('오늘의 학습 현황'), findsOneWidget);

      expect(find.text('다가오는 일정'), findsOneWidget);

      expect(navigationBar.selectedIndex, 0);
    });

    // ----------------------------------------------
    // AC02. 기본 화면 구성 및 이동
    // FR02, FR03
    // ----------------------------------------------

    testWidgets('AC02 - 하단 메뉴를 통한 4개 화면 이동', (WidgetTester tester) async {
      // Arrange
      await launchApp(tester);

      final List<Key> navigationKeys = [navSchedule, navStudy, navMy, navHome];

      final List<Key> pageKeys = [
        const Key('schedulePageTitle'),
        const Key('studyPageTitle'),
        const Key('myPageTitle'),
        const Key('homePageTitle'),
      ];

      final List<int> expectedIndexes = [1, 2, 3, 0];

      // Act & Assert
      for (int i = 0; i < navigationKeys.length; i++) {
        await moveTo(tester, navigationKeys[i]);

        expect(find.byKey(pageKeys[i]), findsOneWidget);

        final NavigationBar navigationBar = tester.widget<NavigationBar>(
          find.byKey(const Key('mainNavigationBar')),
        );

        expect(navigationBar.selectedIndex, expectedIndexes[i]);

        if (expectedIndexes[i] == 1) {
          expect(find.byKey(scheduleDropdown), findsOneWidget);
        }

        if (expectedIndexes[i] == 2) {
          expect(find.byKey(studyDropdown), findsOneWidget);
        }

        if (expectedIndexes[i] == 3) {
          expect(find.byKey(subjectNameField), findsOneWidget);

          expect(find.byKey(registerSubjectButton), findsOneWidget);
        }
      }
    });

    // ----------------------------------------------
    // AC03. 정상 과목 등록
    // FR04, FR08
    // ----------------------------------------------

    testWidgets('AC03 - 정상 과목 등록 및 입력창 초기화', (WidgetTester tester) async {
      // Arrange
      await launchApp(tester);
      await moveTo(tester, navMy);

      expectSubjectCount(tester, 0);

      // Act
      await registerSubject(tester, 'Flutter');

      // Assert
      expectSubjectCount(tester, 1);

      expect(find.text('Flutter'), findsOneWidget);

      expect(find.byKey(const ValueKey<String>('subject-1')), findsOneWidget);

      expect(getInputText(tester), isEmpty);

      expect(find.text('아직 등록된 과목이 없습니다.'), findsNothing);
    });

    // ----------------------------------------------
    // AC04. 과목명 앞뒤 공백 제거
    // FR05, FR08
    // ----------------------------------------------

    testWidgets('AC04 - 앞뒤 공백 제거 후 과목 등록', (WidgetTester tester) async {
      // Arrange
      await launchApp(tester);
      await moveTo(tester, navMy);

      // Act
      await registerSubject(tester, '  Java  ');

      // Assert
      expectSubjectCount(tester, 1);

      expect(find.text('Java'), findsOneWidget);

      expect(find.text('  Java  '), findsNothing);

      expect(getInputText(tester), isEmpty);

      // 실제 드롭다운 데이터의 문자열도 확인
      await moveTo(tester, navSchedule);

      expect(getDropdownNames(tester, scheduleDropdown), equals(['Java']));
    });

    // ----------------------------------------------
    // AC05. 빈 과목명 입력 제한
    // FR06
    // ----------------------------------------------

    testWidgets('AC05 - 빈 과목명 등록 제한', (WidgetTester tester) async {
      // Arrange
      await launchApp(tester);
      await moveTo(tester, navMy);

      expectSubjectCount(tester, 0);

      // Act
      await registerSubject(tester, '');

      // Assert
      expectSubjectCount(tester, 0);

      expect(find.text('과목명을 입력해 주세요.'), findsOneWidget);

      expect(find.byKey(const ValueKey<String>('subject-1')), findsNothing);
    });

    // ----------------------------------------------
    // AC06. 공백만 입력한 경우 등록 제한
    // FR06
    // ----------------------------------------------

    testWidgets('AC06 - 공백만 입력한 과목명 등록 제한', (WidgetTester tester) async {
      // Arrange
      await launchApp(tester);
      await moveTo(tester, navMy);

      await registerSubject(tester, 'Flutter');

      // Act
      await registerSubject(tester, '   ');

      // Assert
      expectSubjectCount(tester, 1);

      expect(find.text('과목명을 입력해 주세요.'), findsOneWidget);

      expect(find.text('Flutter'), findsOneWidget);

      expect(getInputText(tester), '   ');
    });

    // ----------------------------------------------
    // AC07. 동일 과목명 중복 등록 제한
    // FR07
    // ----------------------------------------------

    testWidgets('AC07 - 동일 과목명 및 공백 포함 중복 등록 제한', (WidgetTester tester) async {
      // Arrange
      await launchApp(tester);
      await moveTo(tester, navMy);

      await registerSubject(tester, 'Flutter');

      // Act 1
      await registerSubject(tester, 'Flutter');

      // Assert 1
      expectSubjectCount(tester, 1);

      expect(find.text('이미 등록된 과목입니다.'), findsOneWidget);

      // Act 2
      await registerSubject(tester, '  Flutter  ');

      // Assert 2
      expectSubjectCount(tester, 1);

      expect(find.text('이미 등록된 과목입니다.'), findsOneWidget);

      expect(find.byKey(const ValueKey<String>('subject-1')), findsOneWidget);

      expect(find.byKey(const ValueKey<String>('subject-2')), findsNothing);

      expect(getInputText(tester), '  Flutter  ');
    });

    // ----------------------------------------------
    // AC08. 일정 화면에서 과목 선택
    // FR09
    // ----------------------------------------------

    testWidgets('AC08 - 일정 화면에서 등록된 과목 선택', (WidgetTester tester) async {
      // Arrange
      await launchApp(tester);
      await moveTo(tester, navMy);

      await registerSubject(tester, 'Flutter');
      await registerSubject(tester, 'Java');

      await moveTo(tester, navSchedule);

      expect(
        getDropdownNames(tester, scheduleDropdown),
        equals(['Flutter', 'Java']),
      );

      expect(getDropdown(tester, scheduleDropdown).value, isNull);

      // Act
      await selectSubject(tester, scheduleDropdown, 'Java');

      // Assert
      expect(getSelectedSubjectName(tester, scheduleDropdown), 'Java');

      expect(getDropdown(tester, scheduleDropdown).value, '2');
    });

    // ----------------------------------------------
    // AC09. 공부 화면에서 과목 선택
    // FR10
    // ----------------------------------------------

    testWidgets('AC09 - 공부 화면에서 등록된 과목 선택', (WidgetTester tester) async {
      // Arrange
      await launchApp(tester);
      await moveTo(tester, navMy);

      await registerSubject(tester, 'Flutter');
      await registerSubject(tester, 'Java');

      await moveTo(tester, navStudy);

      expect(
        getDropdownNames(tester, studyDropdown),
        equals(['Flutter', 'Java']),
      );

      // Act
      await selectSubject(tester, studyDropdown, 'Flutter');

      // Assert
      expect(getSelectedSubjectName(tester, studyDropdown), 'Flutter');

      expect(getDropdown(tester, studyDropdown).value, '1');
    });

    // ----------------------------------------------
    // AC10. 초기 빈 데이터 상태 처리
    // FR11
    // ----------------------------------------------

    testWidgets('AC10 - 초기 빈 상태 안내 및 과목 선택 제한', (WidgetTester tester) async {
      // Arrange
      await launchApp(tester);

      // Assert: 홈 화면
      expect(find.byKey(const Key('homeStudyEmpty')), findsOneWidget);

      expect(find.byKey(const Key('homeScheduleEmpty')), findsOneWidget);

      expect(find.text('마이 화면에서 과목을 등록하세요.'), findsOneWidget);

      // Act: 일정 화면 이동
      await moveTo(tester, navSchedule);

      // Assert: 일정 화면
      expect(find.text('등록된 과목이 없습니다.'), findsOneWidget);

      expect(getDropdown(tester, scheduleDropdown).items, isEmpty);

      expect(getDropdown(tester, scheduleDropdown).onChanged, isNull);

      expect(getDropdown(tester, scheduleDropdown).value, isNull);

      // Act: 공부 화면 이동
      await moveTo(tester, navStudy);

      // Assert: 공부 화면
      expect(find.text('등록된 과목이 없습니다.'), findsOneWidget);

      expect(getDropdown(tester, studyDropdown).items, isEmpty);

      expect(getDropdown(tester, studyDropdown).onChanged, isNull);

      expect(getDropdown(tester, studyDropdown).value, isNull);

      // Act: 마이 화면 이동
      await moveTo(tester, navMy);

      // Assert: 마이 화면
      expectSubjectCount(tester, 0);

      expect(find.byKey(const Key('mySubjectEmpty')), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // ----------------------------------------------
    // AC11. 화면 이동 후 과목 데이터 유지
    // FR12
    // ----------------------------------------------

    testWidgets('AC11 - 화면 이동 후 기존 과목 데이터 유지', (WidgetTester tester) async {
      // Arrange
      await launchApp(tester);
      await moveTo(tester, navMy);

      await registerSubject(tester, 'Flutter');
      await registerSubject(tester, 'Java');

      expectSubjectCount(tester, 2);

      // Act
      await moveTo(tester, navHome);
      await moveTo(tester, navSchedule);

      expect(
        getDropdownNames(tester, scheduleDropdown),
        equals(['Flutter', 'Java']),
      );

      await moveTo(tester, navStudy);

      expect(
        getDropdownNames(tester, studyDropdown),
        equals(['Flutter', 'Java']),
      );

      await moveTo(tester, navMy);

      // Assert
      expectSubjectCount(tester, 2);

      expect(find.text('Flutter'), findsOneWidget);
      expect(find.text('Java'), findsOneWidget);

      expect(find.byKey(const ValueKey<String>('subject-1')), findsOneWidget);

      expect(find.byKey(const ValueKey<String>('subject-2')), findsOneWidget);
    });

    // ----------------------------------------------
    // AC12. 추가 등록 데이터의 화면 간 반영
    // FR09, FR10, FR12
    // ----------------------------------------------

    testWidgets('AC12 - 추가 등록 과목이 일정과 공부 화면에 반영', (WidgetTester tester) async {
      // Arrange
      await launchApp(tester);
      await moveTo(tester, navMy);

      await registerSubject(tester, 'Flutter');

      await moveTo(tester, navSchedule);

      expect(getDropdownNames(tester, scheduleDropdown), equals(['Flutter']));

      await moveTo(tester, navStudy);

      expect(getDropdownNames(tester, studyDropdown), equals(['Flutter']));

      // Act
      await moveTo(tester, navMy);
      await registerSubject(tester, 'Python');

      // Assert: 마이 화면
      expectSubjectCount(tester, 2);

      expect(find.text('Flutter'), findsOneWidget);
      expect(find.text('Python'), findsOneWidget);

      // Assert: 일정 화면
      await moveTo(tester, navSchedule);

      expect(
        getDropdownNames(tester, scheduleDropdown),
        equals(['Flutter', 'Python']),
      );

      // Assert: 공부 화면
      await moveTo(tester, navStudy);

      expect(
        getDropdownNames(tester, studyDropdown),
        equals(['Flutter', 'Python']),
      );
    });
  });

  // ==================================================
  // 4. 추가 안정성 테스트
  // 기존 AC 개수는 변경하지 않음
  // ==================================================

  group('StepUp 추가 안정성 테스트', () {
    // ----------------------------------------------
    // ST01. 화면별 선택 상태 독립 관리
    // ----------------------------------------------

    testWidgets('ST01 - 일정과 공부의 선택 과목 독립 유지', (WidgetTester tester) async {
      // Arrange
      await launchApp(tester);
      await moveTo(tester, navMy);

      await registerSubject(tester, 'Flutter');
      await registerSubject(tester, 'Java');

      // Act
      await moveTo(tester, navSchedule);

      await selectSubject(tester, scheduleDropdown, 'Java');

      await moveTo(tester, navStudy);

      expect(getDropdown(tester, studyDropdown).value, isNull);

      await selectSubject(tester, studyDropdown, 'Flutter');

      // Assert
      await moveTo(tester, navSchedule);

      expect(getSelectedSubjectName(tester, scheduleDropdown), 'Java');

      await moveTo(tester, navStudy);

      expect(getSelectedSubjectName(tester, studyDropdown), 'Flutter');
    });

    // ----------------------------------------------
    // ST02. 입력 오류 복구 및 ID 고유성
    // ----------------------------------------------

    testWidgets('ST02 - 입력 실패 후 정상 등록 및 ID 고유성', (WidgetTester tester) async {
      // Arrange
      await launchApp(tester);
      await moveTo(tester, navMy);

      // Act
      await registerSubject(tester, '');
      await registerSubject(tester, 'Flutter');
      await registerSubject(tester, 'Flutter');
      await registerSubject(tester, 'Java');
      await registerSubject(tester, 'Python');

      // Assert
      expectSubjectCount(tester, 3);

      expect(find.byKey(const ValueKey<String>('subject-1')), findsOneWidget);

      expect(find.byKey(const ValueKey<String>('subject-2')), findsOneWidget);

      expect(find.byKey(const ValueKey<String>('subject-3')), findsOneWidget);

      expect(find.byKey(const ValueKey<String>('subject-4')), findsNothing);

      expect(find.text('과목명을 입력해 주세요.'), findsNothing);

      expect(find.text('이미 등록된 과목입니다.'), findsNothing);

      expect(getInputText(tester), isEmpty);

      await moveTo(tester, navSchedule);

      final List<String?> ids = getDropdown(
        tester,
        scheduleDropdown,
      ).items!.map((item) => item.value).toList();

      expect(ids, equals(['1', '2', '3']));
      expect(ids.toSet().length, 3);
    });

    // ----------------------------------------------
    // ST03. 동일 문자열 기준 중복 검사
    // ----------------------------------------------

    testWidgets('ST03 - 영문 대소문자가 다른 과목명은 별도 등록', (WidgetTester tester) async {
      // Arrange
      await launchApp(tester);
      await moveTo(tester, navMy);

      // Act
      await registerSubject(tester, 'Flutter');
      await registerSubject(tester, 'flutter');

      // Assert
      expectSubjectCount(tester, 2);

      expect(find.text('Flutter'), findsOneWidget);
      expect(find.text('flutter'), findsOneWidget);

      expect(find.text('이미 등록된 과목입니다.'), findsNothing);
    });

    // ----------------------------------------------
    // ST04. 창 크기 변경 및 긴 과목명 대응
    // ----------------------------------------------

    testWidgets('ST04 - 좁은 화면과 긴 과목명에서 레이아웃 오류 방지', (
      WidgetTester tester,
    ) async {
      // Arrange
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1200, 800);

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await launchApp(tester);

      expect(tester.takeException(), isNull);

      // Act: 좁은 화면으로 변경
      tester.view.physicalSize = const Size(360, 640);
      await tester.pumpAndSettle();

      // Assert: 홈 화면
      expect(tester.takeException(), isNull);

      await moveTo(tester, navMy);

      const String longName =
          'Flutter 모바일 애플리케이션 개발 및 '
          '사용자 인터페이스 설계 프로젝트 실습 과목';

      await registerSubject(tester, longName);

      // Assert: 마이 화면
      expectSubjectCount(tester, 1);

      expect(find.text(longName), findsOneWidget);

      expect(tester.takeException(), isNull);

      // Assert: 일정 화면
      await moveTo(tester, navSchedule);

      expect(getDropdownNames(tester, scheduleDropdown), equals([longName]));

      await selectSubject(tester, scheduleDropdown, longName);

      expect(getSelectedSubjectName(tester, scheduleDropdown), longName);

      expect(tester.takeException(), isNull);

      // Assert: 공부 화면
      await moveTo(tester, navStudy);

      expect(getDropdownNames(tester, studyDropdown), equals([longName]));

      await selectSubject(tester, studyDropdown, longName);

      expect(tester.takeException(), isNull);

      // Act: 다시 넓은 화면으로 변경
      tester.view.physicalSize = const Size(1200, 800);
      await tester.pumpAndSettle();

      await moveTo(tester, navMy);

      // Assert: 데이터 유지 및 화면 오류 없음
      expectSubjectCount(tester, 1);
      expect(tester.takeException(), isNull);
    });
  });

  // AC13은 위젯 테스트가 아닌
  // 실제 Windows 앱 완전 종료 및 재실행으로 확인한다.
  group('StepUp 11주차 일정 테스트', () {
    const titleKey = Key('scheduleTitleField');
    const dateKey = Key('scheduleDateButton');
    const registerKey = Key('registerScheduleButton');
    const examKey = Key('scheduleExam');
    const assignmentKey = Key('scheduleAssignment');

    Future<void> tapKey(WidgetTester tester, Key key) async {
      await tester.ensureVisible(find.byKey(key));
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
    }

    Future<void> setup(WidgetTester tester) async {
      await launchApp(tester);
      await moveTo(tester, navMy);
      await registerSubject(tester, 'Flutter');
      await registerSubject(tester, 'Java');
      await moveTo(tester, navSchedule);
      await selectSubject(tester, scheduleDropdown, 'Flutter');
    }

    Future<void> chooseDate(WidgetTester tester, String date) async {
      await tapKey(tester, dateKey);
      // 기본 Material 날짜 선택창의 텍스트 입력 모드 사용.
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.byType(TextField),
        ),
        date,
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    Future<void> fill(
      WidgetTester tester,
      String title,
      Key type,
      String date,
    ) async {
      await tapKey(tester, type);
      await tester.ensureVisible(find.byKey(titleKey));
      await tester.enterText(find.byKey(titleKey), title);
      await chooseDate(tester, date);
    }

    void count(WidgetTester tester, int expected) {
      expect(
        tester.widget<Text>(find.byKey(const Key('scheduleCount'))).data,
        '$expected개',
      );
    }

    testWidgets('SC01 - 등록, 과거 날짜, 정렬, 과목별 조회 및 화면 이동', (tester) async {
      await setup(tester);
      await fill(tester, '  기말고사  ', examKey, '12/18/2026');
      await tapKey(tester, registerKey);
      count(tester, 1);
      expect(find.text('기말고사'), findsOneWidget);
      expect(getSelectedSubjectName(tester, scheduleDropdown), 'Flutter');
      expect(
        tester.widget<TextField>(find.byKey(titleKey)).controller!.text,
        isEmpty,
      );
      expect(tester.widget<ChoiceChip>(find.byKey(examKey)).selected, isFalse);
      expect(find.text('날짜 선택'), findsOneWidget);
      await fill(tester, '과제 A', assignmentKey, '01/01/2020');
      await tapKey(tester, registerKey);
      count(tester, 2);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey<String>('schedule-2'))).dy,
        lessThan(
          tester
              .getTopLeft(find.byKey(const ValueKey<String>('schedule-1')))
              .dy,
        ),
      );
      await selectSubject(tester, scheduleDropdown, 'Java');
      count(tester, 0);
      await fill(tester, 'Java 과제', assignmentKey, '12/18/2026');
      await tapKey(tester, registerKey);
      count(tester, 1);
      expect(find.text('기말고사'), findsNothing);
      await moveTo(tester, navHome);
      expect(find.byKey(const Key('homeScheduleEmpty')), findsNothing);
      await moveTo(tester, navSchedule);
      await selectSubject(tester, scheduleDropdown, 'Flutter');
      count(tester, 2);
      expect(find.text('Java 과제'), findsNothing);
    });

    testWidgets('SC02 - 빈 과목, 미선택, 빈 제목, 날짜 누락 검증', (tester) async {
      await launchApp(tester);
      await moveTo(tester, navSchedule);
      expect(
        tester.widget<FilledButton>(find.byKey(registerKey)).onPressed,
        isNull,
      );
      await moveTo(tester, navMy);
      await registerSubject(tester, 'Flutter');
      await moveTo(tester, navSchedule);
      await tapKey(tester, registerKey);
      expect(find.text('과목을 선택해 주세요.'), findsWidgets);
      await selectSubject(tester, scheduleDropdown, 'Flutter');
      await tapKey(tester, registerKey);
      expect(find.text('일정 유형을 선택해 주세요.'), findsOneWidget);
      await tapKey(tester, examKey);
      await tester.ensureVisible(find.byKey(titleKey));
      await tester.enterText(find.byKey(titleKey), '   ');
      await tapKey(tester, registerKey);
      expect(find.text('일정명을 입력해 주세요.'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byKey(titleKey)).controller!.text,
        '   ',
      );
      await tester.ensureVisible(find.byKey(titleKey));
      await tester.enterText(find.byKey(titleKey), '시험 A');
      await tapKey(tester, registerKey);
      expect(find.text('날짜를 선택해 주세요.'), findsOneWidget);
      count(tester, 0);
      await chooseDate(tester, '12/18/2026');
      await tapKey(tester, registerKey);
      count(tester, 1);
      expect(find.byKey(const ValueKey<String>('schedule-1')), findsOneWidget);
    });

    testWidgets('SC03 - 중복 제한, 실패 입력 유지, 연속 등록 방지', (tester) async {
      await setup(tester);
      await fill(tester, '시험 A', examKey, '12/18/2026');
      await tapKey(tester, registerKey);
      await tapKey(tester, registerKey);
      count(tester, 1);
      await fill(tester, '  시험 A  ', examKey, '12/18/2026');
      await tapKey(tester, registerKey);
      count(tester, 1);
      expect(find.text('이미 등록된 일정입니다.'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byKey(titleKey)).controller!.text,
        '  시험 A  ',
      );
      expect(tester.widget<ChoiceChip>(find.byKey(examKey)).selected, isTrue);
      expect(find.text('2026-12-18'), findsWidgets);
      await tapKey(tester, assignmentKey);
      await tapKey(tester, registerKey);
      count(tester, 2);
      expect(find.byKey(const ValueKey<String>('schedule-2')), findsOneWidget);
      expect(find.byKey(const Key('scheduleError')), findsNothing);
    });
  });

  group('StepUp 12주차 공부 타이머 테스트', () {
    const timerDisplayKey = Key('studyTimerDisplay');
    const timerStatusKey = Key('studyTimerStatus');
    const startButtonKey = Key('startTimerButton');
    const stopButtonKey = Key('stopTimerButton');
    const studyErrorKey = Key('studyError');

    String timerText(WidgetTester tester) =>
        tester.widget<Text>(find.byKey(timerDisplayKey)).data!;

    String statusText(WidgetTester tester) =>
        tester.widget<Text>(find.byKey(timerStatusKey)).data!;

    FilledButton startButton(WidgetTester tester) =>
        tester.widget<FilledButton>(find.byKey(startButtonKey));

    OutlinedButton stopButton(WidgetTester tester) =>
        tester.widget<OutlinedButton>(find.byKey(stopButtonKey));

    Future<void> tapTimerButton(WidgetTester tester, Key key) async {
      await tester.ensureVisible(find.byKey(key));
      await tester.tap(find.byKey(key));
      await tester.pump();
    }

    testWidgets('TM01 - 정상: 타이머 시작, 경과 시간 표시, 화면 이동 유지 및 종료', (tester) async {
      await launchApp(tester);
      await moveTo(tester, navMy);
      await registerSubject(tester, 'Flutter');
      await moveTo(tester, navStudy);

      expect(timerText(tester), '00:00:00');
      expect(statusText(tester), '대기 중');
      expect(startButton(tester).onPressed, isNotNull);
      expect(stopButton(tester).onPressed, isNull);

      await selectSubject(tester, studyDropdown, 'Flutter');
      await tapTimerButton(tester, startButtonKey);

      expect(statusText(tester), '공부 중');
      expect(startButton(tester).onPressed, isNull);
      expect(stopButton(tester).onPressed, isNotNull);

      await tester.pump(const Duration(seconds: 3));
      expect(timerText(tester), '00:00:03');

      await tester.tap(find.byKey(navHome));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byKey(navStudy));
      await tester.pump();
      expect(timerText(tester), '00:00:05');

      await tapTimerButton(tester, stopButtonKey);
      expect(statusText(tester), '공부 종료');
      expect(timerText(tester), '00:00:05');
      expect(startButton(tester).onPressed, isNotNull);
      expect(stopButton(tester).onPressed, isNull);

      await tester.pump(const Duration(seconds: 2));
      expect(timerText(tester), '00:00:05');
    });

    testWidgets('TM02 - 경계: 과목 미등록, 과목 미선택, 0초 종료, 실행 중 과목 고정, 시분초 포맷', (
      tester,
    ) async {
      await launchApp(tester);
      await moveTo(tester, navStudy);

      expect(startButton(tester).onPressed, isNull);
      expect(stopButton(tester).onPressed, isNull);
      expect(timerText(tester), '00:00:00');

      await moveTo(tester, navMy);
      await registerSubject(tester, 'Flutter');
      await registerSubject(tester, 'Java');
      await moveTo(tester, navStudy);

      await tapTimerButton(tester, startButtonKey);
      expect(find.byKey(studyErrorKey), findsOneWidget);
      expect(find.text('과목을 선택해 주세요.'), findsOneWidget);
      expect(statusText(tester), '대기 중');
      expect(timerText(tester), '00:00:00');
      expect(stopButton(tester).onPressed, isNull);

      await selectSubject(tester, studyDropdown, 'Flutter');
      expect(find.byKey(studyErrorKey), findsNothing);

      await tapTimerButton(tester, startButtonKey);
      await tapTimerButton(tester, stopButtonKey);
      expect(statusText(tester), '공부 종료');
      expect(timerText(tester), '00:00:00');

      await tapTimerButton(tester, startButtonKey);
      await selectSubject(tester, studyDropdown, 'Java');
      expect(getSelectedSubjectName(tester, studyDropdown), 'Flutter');
      await tapTimerButton(tester, stopButtonKey);

      await tapTimerButton(tester, startButtonKey);
      await tester.pump(const Duration(seconds: 3661));
      expect(timerText(tester), '01:01:01');

      await tapTimerButton(tester, stopButtonKey);
      expect(statusText(tester), '공부 종료');
    });

    testWidgets('TM03 - 반복: 종료 후 재시작 초기화 및 과목 변경 반복 측정', (tester) async {
      await launchApp(tester);
      await moveTo(tester, navMy);
      await registerSubject(tester, 'Flutter');
      await registerSubject(tester, 'Java');
      await moveTo(tester, navStudy);
      await selectSubject(tester, studyDropdown, 'Flutter');

      // 1차 측정
      await tapTimerButton(tester, startButtonKey);
      await tester.pump(const Duration(seconds: 3));
      await tapTimerButton(tester, stopButtonKey);
      expect(timerText(tester), '00:00:03');
      expect(statusText(tester), '공부 종료');

      // 2차 측정 (초기화 후 재측정)
      await tapTimerButton(tester, startButtonKey);
      expect(timerText(tester), '00:00:00');
      expect(statusText(tester), '공부 중');
      await tester.pump(const Duration(seconds: 2));
      await tapTimerButton(tester, stopButtonKey);
      expect(timerText(tester), '00:00:02');
      expect(statusText(tester), '공부 종료');

      // 3차 측정 (과목 변경 후 측정)
      await selectSubject(tester, studyDropdown, 'Java');
      await tapTimerButton(tester, startButtonKey);
      await tester.pump(const Duration(seconds: 4));
      await tapTimerButton(tester, stopButtonKey);
      expect(timerText(tester), '00:00:04');
      expect(statusText(tester), '공부 종료');
    });
  });
}
