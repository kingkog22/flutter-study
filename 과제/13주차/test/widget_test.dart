import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:step_up/ai_study_recommendation_dialog.dart';
import 'package:step_up/ai_study_recommendation_model.dart';
import 'package:step_up/dev_api_test_page.dart';
import 'package:step_up/exam_form_page.dart';
import 'package:step_up/exam_selection_dialog.dart';
import 'package:step_up/gemini_proxy_service.dart';
import 'package:step_up/main.dart';

void main() {
  testWidgets('StepUpApp loads home screen', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const StepUpApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('StepUp'), findsWidgets);
    expect(find.text('오늘의 공부를 시작해 봐요!'), findsOneWidget);
    expect(find.text('나의 시험 일정'), findsOneWidget);
  });

  testWidgets(
    'Deleting an exam removes its timer snapshot from SharedPreferences',
    (WidgetTester tester) async {
      final exam = ExamInfo(
        id: 'exam_1',
        subject: '운영체제',
        grade: 'A+',
        examDate: DateTime(2026, 12, 20),
        dailyStudyMinutes: 120,
        chapters: [ChapterInfo(name: '프로세스', level: '보통')],
      );

      SharedPreferences.setMockInitialValues({
        'stepup_exams_v2': jsonEncode([exam.toMap()]),
        'stepup_tasks_v2': jsonEncode([]),
        'stepup_sessions_v1': jsonEncode([]),
        'stepup_timer_exam_1': jsonEncode({'seconds': 180, 'taskId': null}),
      });

      await tester.pumpWidget(const StepUpApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('운영체제'), findsWidgets);

      final deleteButton = find.byTooltip('삭제');
      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(TextButton, '삭제'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('stepup_timer_exam_1'), isNull);
    },
  );

  testWidgets(
    'Deleting a study task clears deleted taskId from timer snapshot',
    (WidgetTester tester) async {
      final exam = ExamInfo(
        id: 'exam_1',
        subject: '자료구조',
        grade: 'A+',
        examDate: DateTime(2026, 12, 20),
        dailyStudyMinutes: 120,
        chapters: [ChapterInfo(name: '트리', level: '보통')],
      );
      final task = StudyTask(
        id: 'task_1',
        examId: 'exam_1',
        title: '이진 탐색 트리 복습',
        minutes: 30,
      );

      SharedPreferences.setMockInitialValues({
        'stepup_exams_v2': jsonEncode([exam.toMap()]),
        'stepup_tasks_v2': jsonEncode([task.toMap()]),
        'stepup_sessions_v1': jsonEncode([]),
        'stepup_timer_exam_1': jsonEncode({'seconds': 120, 'taskId': 'task_1'}),
      });

      await tester.pumpWidget(const StepUpApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final removeTaskButton = find.byTooltip('항목 삭제');
      await tester.ensureVisible(removeTaskButton);
      await tester.tap(removeTaskButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final prefs = await SharedPreferences.getInstance();
      final timerSnapshot = jsonDecode(
        prefs.getString('stepup_timer_exam_1')!,
      ) as Map<String, dynamic>;
      expect(timerSnapshot['taskId'], isNull);
      expect(timerSnapshot['seconds'], 120);
    },
  );

  testWidgets(
    'Mobile narrow screen (375px) renders long texts, task dialog with keyboard, and timer without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      final exam = ExamInfo(
        id: 'exam_long',
        subject: '인공지능 기반 고급 소프트웨어 공학 및 분산 시스템 설계 기말고사',
        grade: 'A+',
        examDate: DateTime(2026, 12, 20),
        dailyStudyMinutes: 120,
        chapters: [ChapterInfo(name: '대규모 분산 트랜잭션과 합의 알고리즘 심화', level: '어려움')],
      );
      final task = StudyTask(
        id: 'task_long',
        examId: 'exam_long',
        title: 'Raft 및 Paxos 합의 알고리즘 논문 핵심 정리 및 기출문제 3회독 풀이',
        minutes: 60,
      );

      SharedPreferences.setMockInitialValues({
        'stepup_exams_v2': jsonEncode([exam.toMap()]),
        'stepup_tasks_v2': jsonEncode([task.toMap()]),
        'stepup_sessions_v1': jsonEncode([]),
      });

      await tester.pumpWidget(const StepUpApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify bottom NavigationBar is shown on < 850px
      expect(find.byType(NavigationBar), findsOneWidget);

      // Open add task dialog and simulate mobile keyboard open
      final addTaskBtn = find.text('할 일 추가');
      await tester.ensureVisible(addTaskBtn);
      await tester.tap(addTaskBtn);
      await tester.pumpAndSettle();

      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Close dialog
      await tester.tap(find.text('취소'));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      // Open timer page on small height screen
      tester.view.physicalSize = const Size(375, 420);
      await tester.pump();
      final startBtn = find.text('공부 시작하기');
      await tester.ensureVisible(startBtn);
      await tester.tap(startBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('DevApiTestPage opens and validates empty prompt / token without calling API', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: DevApiTestPage(
          proxyService: GeminiProxyService(
            tokenProvider: MemoryTokenProvider(null),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gemini API 연동 검증 (개발자 전용)'), findsOneWidget);
    expect(find.text('TEST_TOKEN을 입력해 주세요.'), findsNothing);

    // TEST_TOKEN 없이 전송 시도
    await tester.tap(find.text('Gemini에 테스트 전송'));
    await tester.pumpAndSettle();

    expect(find.text('TEST_TOKEN을 입력해 주세요.'), findsOneWidget);
  });

  testWidgets('AI 추천받기 버튼 클릭 시 시험 미등록 상태면 안내 표시', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const StepUpApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final aiBtn = find.text('AI 추천받기');
    expect(aiBtn, findsOneWidget);
    await tester.ensureVisible(aiBtn);
    await tester.tap(aiBtn);
    await tester.pump();

    expect(find.text('먼저 시험을 등록해 주세요.'), findsOneWidget);
  });

  testWidgets('AiStudyRecommendationDialog UI 렌더링, 전체 선택/해제 및 초과 안내 검증', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final exam = ExamInfo(
      id: 'exam_dialog_test',
      subject: '소프트웨어공학',
      grade: 'A+',
      examDate: DateTime.now().add(const Duration(days: 5)),
      dailyStudyMinutes: 60,
      chapters: [ChapterInfo(name: '디자인 패턴', level: '어려움')],
    );

    final recommendation = AiStudyRecommendation(
      targetExamId: exam.id,
      generalStrategy: 'A+ 달성을 위해 디자인 패턴 핵심 구조를 파악하세요.',
      chapterTips: [
        const ChapterStudyTip(chapterName: '디자인 패턴', tip: '싱글톤과 팩토리 패턴 비교 정리')
      ],
      recommendedTasks: [
        AiRecommendedTask(
          title: '싱글톤 패턴 스레드 안전성 코드 구현',
          minutes: 45,
          reason: '핵심 빈출 유형',
          chapterName: '디자인 패턴',
          isSelected: true,
        ),
        AiRecommendedTask(
          title: '팩토리 메서드 vs 추상 팩토리 비교 요약',
          minutes: 30,
          reason: '개념 구별 정리',
          chapterName: '디자인 패턴',
          isSelected: true,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AiStudyRecommendationDialog(
            exam: exam,
            daysLeft: 5,
            proxyService: GeminiProxyService(),
            prompt: 'prompt',
            existingTaskTitles: const [],
            initialRecommendation: recommendation,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. 헤더 및 기본 요소 확인
    expect(find.text('AI 맞춤형 공부 계획 추천'), findsOneWidget);
    expect(find.text('아래로 스크롤하여 원하는 공부 항목을 선택하세요'), findsOneWidget);
    expect(find.byType(Scrollbar), findsOneWidget);
    expect(find.text('소프트웨어공학'), findsOneWidget);
    expect(find.text('A+ 달성을 위해 디자인 패턴 핵심 구조를 파악하세요.'), findsOneWidget);
    expect(find.text('싱글톤과 팩토리 패턴 비교 정리'), findsOneWidget);

    // 2. 초기 상태 (총 75분으로 하루 가능 60분 초과 -> 안내 배지 노출)
    expect(find.text('선택 2개 · 총 75분'), findsOneWidget);
    expect(find.text('하루 공부 가능 시간 초과'), findsOneWidget);

    // 3. 전체 해제 토글
    await tester.tap(find.text('전체 해제'));
    await tester.pumpAndSettle();

    expect(find.text('선택 0개 · 총 0분'), findsOneWidget);
    expect(find.text('하루 공부 가능 시간 초과'), findsNothing);
    expect(find.text('항목을 선택해 주세요'), findsOneWidget);

    // 4. 개별 체크박스 하나 선택 (45분 -> 초과 해제)
    final itemFinder = find.text('싱글톤 패턴 스레드 안전성 코드 구현');
    await tester.ensureVisible(itemFinder);
    await tester.tap(itemFinder);
    await tester.pumpAndSettle();

    expect(find.text('선택 1개 · 총 45분'), findsOneWidget);
    expect(find.text('선택한 항목 추가하기 (1개)'), findsOneWidget);
    expect(find.text('하루 공부 가능 시간 초과'), findsNothing);
  });

  testWidgets('다이얼로그 종료 후에도 기존 홈 화면이 백화되지 않고 정상 유지되는지 검증', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final exam = ExamInfo(
      id: 'exam_keep_home',
      subject: '컴퓨터네트워크',
      grade: 'A+',
      examDate: DateTime.now().add(const Duration(days: 10)),
      dailyStudyMinutes: 90,
      chapters: [ChapterInfo(name: 'TCP/IP', level: '보통')],
    );

    SharedPreferences.setMockInitialValues({
      'stepup_exams_v2': jsonEncode([exam.toMap()]),
      'stepup_tasks_v2': jsonEncode([]),
      'stepup_sessions_v1': jsonEncode([]),
    });

    await tester.pumpWidget(const StepUpApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('컴퓨터네트워크'), findsWidgets);

    // AI 추천받기 클릭 -> 토큰 미설정 상태 다이얼로그 노출 확인
    final aiBtn = find.text('AI 추천받기');
    await tester.ensureVisible(aiBtn);
    await tester.tap(aiBtn);
    await tester.pumpAndSettle();

    expect(find.text('AI 학습 코치 인증'), findsOneWidget);

    // 취소 클릭
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();

    // 다이얼로그가 닫힌 후에도 홈 화면의 요소들이 살아있는지(백화 현상 방지) 검증
    expect(find.text('컴퓨터네트워크'), findsWidgets);
    expect(find.text('공부할 항목'), findsOneWidget);
    expect(find.text('오늘의 공부를 시작해 봐요!'), findsOneWidget);
  });

  testWidgets('선택한 AI 추천 항목이 홈 화면 공부 목록 및 SharedPreferences에 정상 등록되고 기존 항목 유지 및 중복 방지 검증', (
    WidgetTester tester,
  ) async {
    final exam = ExamInfo(
      id: 'exam_ai_add',
      subject: '알고리즘',
      grade: 'A+',
      examDate: DateTime.now().add(const Duration(days: 7)),
      dailyStudyMinutes: 120,
      chapters: [ChapterInfo(name: '정렬', level: '보통')],
    );

    final existingTask = StudyTask(
      id: 'existing_1',
      examId: 'exam_ai_add',
      title: '퀵 정렬 코드 손코딩',
      minutes: 30,
      done: false,
    );

    SharedPreferences.setMockInitialValues({
      'stepup_exams_v2': jsonEncode([exam.toMap()]),
      'stepup_tasks_v2': jsonEncode([existingTask.toMap()]),
      'stepup_sessions_v1': jsonEncode([]),
    });

    final recommendation = AiStudyRecommendation(
      targetExamId: exam.id,
      generalStrategy: '정렬 알고리즘 완벽 대비',
      chapterTips: [],
      recommendedTasks: [
        AiRecommendedTask(
          title: '병합 정렬 시간복잡도 증명',
          minutes: 45,
          reason: '핵심 빈출',
          chapterName: '정렬',
          isSelected: true,
        ),
      ],
    );

    // AiStudyRecommendationDialog에서 항목 선택 후 반환되는 흐름을 직접 시뮬레이션
    List<AiRecommendedTask>? returnedTasks;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  returnedTasks = await showDialog<List<AiRecommendedTask>>(
                    context: context,
                    builder: (_) => AiStudyRecommendationDialog(
                      exam: exam,
                      daysLeft: 7,
                      proxyService: GeminiProxyService(),
                      prompt: 'dummy',
                      existingTaskTitles: [existingTask.title],
                      initialRecommendation: recommendation,
                    ),
                  );
                },
                child: const Text('다이얼로그 열기'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('다이얼로그 열기'));
    await tester.pumpAndSettle();

    expect(find.text('AI 맞춤형 공부 계획 추천'), findsOneWidget);
    expect(find.text('병합 정렬 시간복잡도 증명'), findsOneWidget);

    final addBtn = find.textContaining('선택한 항목 추가하기');
    expect(addBtn, findsOneWidget);
    await tester.tap(addBtn);
    await tester.pumpAndSettle();

    expect(returnedTasks, isNotNull);
    expect(returnedTasks!.length, 1);
    expect(returnedTasks!.first.title, '병합 정렬 시간복잡도 증명');
    expect(returnedTasks!.first.minutes, 45);
  });

  testWidgets('AiStudyRecommendationDialog 오류 발생 시 짧은 한국어 메시지 및 닫기/다시시도 버튼 표시와 Overflow 없음 검증', (
    WidgetTester tester,
  ) async {
    // 375x450 작은 뷰포트에서도 Overflow가 발생하지 않는지 검증
    tester.view.physicalSize = const Size(375, 450);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final exam = ExamInfo(
      id: 'exam_error_test',
      subject: '데이터베이스',
      grade: 'A',
      examDate: DateTime.now().add(const Duration(days: 3)),
      dailyStudyMinutes: 60,
      chapters: [ChapterInfo(name: '정규화', level: '어려움')],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AiStudyRecommendationDialog(
            exam: exam,
            daysLeft: 3,
            proxyService: GeminiProxyService(),
            prompt: 'prompt',
            existingTaskTitles: const [],
            initialErrorMessage: 'AI 추천 결과를 정리하는 중 문제가 발생했습니다.\n잠시 후 다시 시도해 주세요.',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. 헤더 및 에러 카드 요소 검증
    expect(find.text('AI 맞춤형 공부 계획 추천'), findsOneWidget);
    expect(find.text('추천 결과를 불러오지 못했습니다'), findsOneWidget);
    expect(
      find.text('AI 추천 결과를 정리하는 중 문제가 발생했습니다.\n잠시 후 다시 시도해 주세요.'),
      findsOneWidget,
    );

    // 2. JSON 원본 및 원시 코드블록 등이 UI에 노출되지 않음을 검증
    expect(find.textContaining('SyntaxError'), findsNothing);
    expect(find.textContaining('FormatException'), findsNothing);
    expect(find.textContaining('Bad control character'), findsNothing);

    // 3. 닫기 및 다시 시도 버튼 노출 검증
    expect(find.widgetWithText(OutlinedButton, '닫기'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '다시 시도'), findsOneWidget);

    // 4. Overflow 오류가 전혀 발생하지 않았음을 검증
    expect(tester.takeException(), isNull);
  });

  testWidgets('ExamSelectionDialog: 과목 정보 표시, 선택 전 버튼 비활성화, 선택 후 활성화 및 반환값 검증', (
    WidgetTester tester,
  ) async {
    final exam1 = ExamInfo(
      id: 'exam_os',
      subject: '운영체제',
      grade: 'A+',
      examDate: DateTime.now().add(const Duration(days: 4)),
      dailyStudyMinutes: 90,
      chapters: [ChapterInfo(name: '프로세스', level: '어려움')],
    );

    final exam2 = ExamInfo(
      id: 'exam_db',
      subject: '데이터베이스',
      grade: 'A',
      examDate: DateTime.now().add(const Duration(days: 10)),
      dailyStudyMinutes: 60,
      chapters: [
        ChapterInfo(name: '정규화', level: '보통'),
        ChapterInfo(name: '트랜잭션', level: '잘 알고 있음'),
      ],
    );

    ExamInfo? selectedResult;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () async {
                selectedResult = await showDialog<ExamInfo>(
                  context: ctx,
                  builder: (_) => ExamSelectionDialog(exams: [exam1, exam2]),
                );
              },
              child: const Text('과목 선택 열기'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('과목 선택 열기'));
    await tester.pumpAndSettle();

    // 1. 헤더 및 과목 정보 표시 확인
    expect(find.text('AI 추천 대상 과목 선택'), findsOneWidget);
    expect(find.text('운영체제'), findsOneWidget);
    expect(find.text('목표 A+'), findsOneWidget);
    expect(find.text('단원 1개'), findsOneWidget);
    expect(find.text('하루 90분'), findsOneWidget);

    expect(find.text('데이터베이스'), findsOneWidget);
    expect(find.text('목표 A'), findsOneWidget);
    expect(find.text('단원 2개'), findsOneWidget);
    expect(find.text('하루 60분'), findsOneWidget);

    // 2. 선택 전에는 'AI 추천받기' 버튼 비활성화
    final recommendBtnFinder = find.widgetWithText(FilledButton, 'AI 추천받기');
    expect(recommendBtnFinder, findsOneWidget);
    final FilledButton recommendBtn = tester.widget(recommendBtnFinder);
    expect(recommendBtn.onPressed, isNull);

    // 3. '데이터베이스' 과목 카드 탭
    await tester.tap(find.text('데이터베이스'));
    await tester.pumpAndSettle();

    // 4. 선택 후 'AI 추천받기' 버튼 활성화 확인
    final FilledButton enabledRecommendBtn = tester.widget(recommendBtnFinder);
    expect(enabledRecommendBtn.onPressed, isNotNull);

    // 5. 'AI 추천받기' 버튼 탭 -> 다이얼로그 닫히고 exam2가 반환되는지 확인
    await tester.tap(recommendBtnFinder);
    await tester.pumpAndSettle();

    expect(selectedResult, isNotNull);
    expect(selectedResult!.id, 'exam_db');
    expect(selectedResult!.subject, '데이터베이스');
  });

  testWidgets('StepUpApp: 등록된 시험이 1개일 때 과목 선택 다이얼로그 없이 바로 AI 인증 화면으로 진행 검증', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final exam = ExamInfo(
      id: 'exam_single',
      subject: '인공지능',
      grade: 'A+',
      examDate: DateTime.now().add(const Duration(days: 7)),
      dailyStudyMinutes: 90,
      chapters: [ChapterInfo(name: '머신러닝 기초', level: '보통')],
    );

    SharedPreferences.setMockInitialValues({
      'stepup_exams_v2': jsonEncode([exam.toMap()]),
      'stepup_tasks_v2': jsonEncode([]),
      'stepup_sessions_v1': jsonEncode([]),
    });

    await tester.pumpWidget(const StepUpApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('인공지능'), findsWidgets);

    // AI 추천받기 탭
    final aiBtn = find.text('AI 추천받기');
    await tester.ensureVisible(aiBtn);
    await tester.tap(aiBtn);
    await tester.pumpAndSettle();

    // 시험이 1개이므로 과목 선택 다이얼로그는 뜨지 않고 바로 토큰 인증 다이얼로그 표시
    expect(find.text('AI 추천 대상 과목 선택'), findsNothing);
    expect(find.text('AI 학습 코치 인증'), findsOneWidget);

    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
  });

  testWidgets('StepUpApp: 등록된 시험이 2개 이상일 때 과목 선택 팝업 없이 현재 선택된 과목으로 AI 추천 진행 및 UI 강조 검증', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final exam1 = ExamInfo(
      id: 'exam_multi_1',
      subject: '자료구조',
      grade: 'A+',
      examDate: DateTime.now().add(const Duration(days: 5)),
      dailyStudyMinutes: 60,
      chapters: [ChapterInfo(name: '트리', level: '어려움')],
    );

    final exam2 = ExamInfo(
      id: 'exam_multi_2',
      subject: '컴퓨터구조',
      grade: 'A',
      examDate: DateTime.now().add(const Duration(days: 8)),
      dailyStudyMinutes: 90,
      chapters: [ChapterInfo(name: '파이프라이닝', level: '보통')],
    );

    SharedPreferences.setMockInitialValues({
      'stepup_exams_v2': jsonEncode([exam1.toMap(), exam2.toMap()]),
      'stepup_tasks_v2': jsonEncode([]),
      'stepup_sessions_v1': jsonEncode([]),
    });

    await tester.pumpWidget(const StepUpApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // 1. 초기 상태: 첫 번째 과목인 '자료구조'가 현재 선택된 상태
    // 공부할 항목 영역에 과목명 강조, 목표 학점, D-day, 하루 공부 가능 시간 및 빈 목록 안내 문구 확인
    expect(find.text('공부할 항목'), findsOneWidget);
    expect(find.text('자료구조'), findsWidgets);
    expect(find.text('목표 A+'), findsOneWidget);
    expect(find.text('하루 가능 시간: 60분'), findsOneWidget);
    expect(
      find.text('아직 공부할 항목이 없어요. AI 추천을 받거나 직접 추가해 보세요.'),
      findsOneWidget,
    );

    // 2. AI 추천받기 클릭 -> 과목 선택 팝업 없이 바로 인증 다이얼로그 표시 (선택 절차 간소화)
    final aiBtn = find.text('AI 추천받기');
    await tester.ensureVisible(aiBtn);
    await tester.tap(aiBtn);
    await tester.pumpAndSettle();

    expect(find.text('AI 추천 대상 과목 선택'), findsNothing);
    expect(find.text('AI 학습 코치 인증'), findsOneWidget);

    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();

    // 3. '나의 시험 일정'에서 '컴퓨터구조' 타일 탭 시 공부할 항목 영역이 해당 과목 정보로 즉시 갱신
    final exam2Tile = find.widgetWithText(ListTile, '컴퓨터구조');
    await tester.ensureVisible(exam2Tile);
    await tester.tap(exam2Tile);
    await tester.pumpAndSettle();

    expect(find.text('컴퓨터구조'), findsWidgets);
    expect(find.text('목표 A'), findsOneWidget);
    expect(find.text('하루 가능 시간: 90분'), findsOneWidget);

    // 4. '컴퓨터구조'가 선택된 상태에서 AI 추천받기 클릭 -> 역시 팝업 없이 컴퓨터구조 대상으로 바로 인증 표시
    await tester.ensureVisible(aiBtn);
    await tester.tap(aiBtn);
    await tester.pumpAndSettle();

    expect(find.text('AI 추천 대상 과목 선택'), findsNothing);
    expect(find.text('AI 학습 코치 인증'), findsOneWidget);

    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'All-view toggling, subject filtering, linear progress bars, and switching to individual view',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final exam1 = ExamInfo(
        id: 'exam_all_1',
        subject: '운영체제',
        grade: 'A+',
        examDate: DateTime.now().add(const Duration(days: 3)),
        dailyStudyMinutes: 90,
        chapters: [ChapterInfo(name: '스케줄링', level: '보통')],
      );

      final exam2 = ExamInfo(
        id: 'exam_all_2',
        subject: '알고리즘',
        grade: 'A',
        examDate: DateTime.now().add(const Duration(days: 7)),
        dailyStudyMinutes: 60,
        chapters: [ChapterInfo(name: '그리디', level: '쉬움')],
      );

      final task1 = StudyTask(
        id: 'task_all_1',
        examId: 'exam_all_1',
        title: 'CPU 스케줄링 알고리즘 분석',
        minutes: 45,
        done: false,
      );

      final task2 = StudyTask(
        id: 'task_all_2',
        examId: 'exam_all_1',
        title: '라운드 로빈 문제 풀이',
        minutes: 30,
        done: true,
      );

      SharedPreferences.setMockInitialValues({
        'stepup_exams_v2': jsonEncode([exam1.toMap(), exam2.toMap()]),
        'stepup_tasks_v2': jsonEncode([task1.toMap(), task2.toMap()]),
        'stepup_sessions_v1': jsonEncode([]),
      });

      await tester.pumpWidget(const StepUpApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // 1. 기본 상태: 개별 보기 모드 (AI 추천받기 표시)
      expect(find.text('공부할 항목'), findsOneWidget);
      expect(find.text('개별 보기'), findsOneWidget);
      expect(find.text('전체 보기'), findsOneWidget);
      expect(find.text('AI 추천받기'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);

      // 2. 전체 보기 클릭
      final allViewBtn = find.text('전체 보기');
      await tester.ensureVisible(allViewBtn);
      await tester.tap(allViewBtn);
      await tester.pumpAndSettle();

      // 전체 보기 모드에서는 AI 추천받기 버튼 숨김
      expect(find.text('AI 추천받기'), findsNothing);
      expect(find.text('할 일 추가'), findsOneWidget);

      // 과목별 필터 칩 확인 (전체, 운영체제, 알고리즘)
      expect(find.widgetWithText(ChoiceChip, '전체'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, '운영체제'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, '알고리즘'), findsOneWidget);

      // 과목별 진행률 및 가로 진행바 (운영체제: 1/2개 50%, 알고리즘: 0/0개 0%)
      expect(find.text('1/2개 (50%)'), findsOneWidget);
      expect(find.text('0/0개 (0%)'), findsOneWidget);
      expect(find.text('아직 등록된 공부 항목이 없어요'), findsOneWidget); // 알고리즘은 task 없음
      expect(find.byType(LinearProgressIndicator), findsNWidgets(2));

      // 3. 과목별 필터 작동 확인: '알고리즘' 선택 시
      final algoChip = find.widgetWithText(ChoiceChip, '알고리즘');
      await tester.ensureVisible(algoChip);
      await tester.tap(algoChip);
      await tester.pumpAndSettle();

      expect(find.text('1/2개 (50%)'), findsNothing); // 운영체제 숨김
      expect(find.text('0/0개 (0%)'), findsOneWidget); // 알고리즘 유지
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      // '전체' 칩 선택 시 다시 복원
      final totalChip = find.widgetWithText(ChoiceChip, '전체');
      await tester.ensureVisible(totalChip);
      await tester.tap(totalChip);
      await tester.pumpAndSettle();

      expect(find.text('1/2개 (50%)'), findsOneWidget);
      expect(find.text('0/0개 (0%)'), findsOneWidget);

      // 4. 체크박스 토글 시 실시간 진행바 & 텍스트 갱신 확인
      final task1Checkbox = find.widgetWithText(
        CheckboxListTile,
        'CPU 스케줄링 알고리즘 분석',
      );
      await tester.ensureVisible(task1Checkbox);
      await tester.tap(task1Checkbox);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // 1/2 (50%) -> 2/2 (100%) 로 갱신
      expect(find.text('2/2개 (100%)'), findsOneWidget);

      // 5. '나의 시험 일정'에서 과목 클릭 시 개별 보기로 복귀 확인
      final examTile = find.widgetWithText(ListTile, '알고리즘');
      await tester.ensureVisible(examTile);
      await tester.tap(examTile);
      await tester.pumpAndSettle();

      // 개별 보기로 전환되었는지 확인
      expect(find.text('AI 추천받기'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('목표 A'), findsOneWidget);
    },
  );

  testWidgets(
    'All-view renders cleanly without overflow on small mobile viewport',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final exam1 = ExamInfo(
        id: 'exam_mobile_1',
        subject: '매우긴과목명네트워크프로그래밍실습',
        grade: 'A+',
        examDate: DateTime.now().add(const Duration(days: 1)),
        dailyStudyMinutes: 120,
        chapters: [ChapterInfo(name: '소켓', level: '어려움')],
      );

      final task1 = StudyTask(
        id: 'task_m_1',
        examId: 'exam_mobile_1',
        title: 'TCP/IP 3-Way Handshake 및 소켓 프로그래밍 심화 실습 문제 해결하기',
        minutes: 60,
      );

      SharedPreferences.setMockInitialValues({
        'stepup_exams_v2': jsonEncode([exam1.toMap()]),
        'stepup_tasks_v2': jsonEncode([task1.toMap()]),
        'stepup_sessions_v1': jsonEncode([]),
      });

      await tester.pumpWidget(const StepUpApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);

      // 전체 보기 전환
      final allViewBtn = find.text('전체 보기');
      await tester.ensureVisible(allViewBtn);
      await tester.tap(allViewBtn);
      await tester.pumpAndSettle();

      expect(find.text('전체 보기'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Progress card synchronization: individual view, all-view total filter, specific exam filter, live toggle update, and persist/reload',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final exam1 = ExamInfo(
        id: 'exam_p_1',
        subject: 'JSP 웹 프로그래밍',
        grade: 'A+',
        examDate: DateTime.now().add(const Duration(days: 5)),
        dailyStudyMinutes: 60,
        chapters: [ChapterInfo(name: '서블릿', level: '보통')],
      );

      final exam2 = ExamInfo(
        id: 'exam_p_2',
        subject: '알고리즘',
        grade: 'A',
        examDate: DateTime.now().add(const Duration(days: 10)),
        dailyStudyMinutes: 90,
        chapters: [ChapterInfo(name: '정렬', level: '쉬움')],
      );

      // JSP: 1개 완료 / 3개 (33%)
      final task1 = StudyTask(
        id: 'task_p_1',
        examId: 'exam_p_1',
        title: '서블릿 생명주기 학습',
        minutes: 20,
        done: true,
      );
      final task2 = StudyTask(
        id: 'task_p_2',
        examId: 'exam_p_1',
        title: 'JSP 내장 객체 정리',
        minutes: 20,
        done: false,
      );
      final task3 = StudyTask(
        id: 'task_p_3',
        examId: 'exam_p_1',
        title: 'MVC 패턴 실습',
        minutes: 20,
        done: false,
      );

      // 알고리즘: 2개 완료 / 2개 (100%)
      final task4 = StudyTask(
        id: 'task_p_4',
        examId: 'exam_p_2',
        title: '퀵 정렬 복습',
        minutes: 45,
        done: true,
      );
      final task5 = StudyTask(
        id: 'task_p_5',
        examId: 'exam_p_2',
        title: '병합 정렬 실습',
        minutes: 45,
        done: true,
      );

      SharedPreferences.setMockInitialValues({
        'stepup_exams_v2': jsonEncode([exam1.toMap(), exam2.toMap()]),
        'stepup_tasks_v2': jsonEncode([
          task1.toMap(),
          task2.toMap(),
          task3.toMap(),
          task4.toMap(),
          task5.toMap(),
        ]),
        'stepup_sessions_v1': jsonEncode([]),
      });

      await tester.pumpWidget(const StepUpApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // 1. 개별 보기 (초기 선택 과목: JSP 웹 프로그래밍)
      expect(find.text('학습 진행률 · JSP 웹 프로그래밍'), findsOneWidget);
      expect(find.text('33%'), findsOneWidget);
      expect(find.text('완료한 학습  1 / 3개'), findsOneWidget);
      expect(find.text('하루 공부 가능 시간  60분'), findsOneWidget);

      // 2. 전체 보기 전환 ('전체' 필터 기본 선택)
      final allViewBtn = find.text('전체 보기');
      await tester.ensureVisible(allViewBtn);
      await tester.tap(allViewBtn);
      await tester.pumpAndSettle();

      // 전체 과목 합산: 3개 완료 / 5개 (60%), 하루 가능 시간 합계: 150분
      expect(find.text('학습 진행률 · 전체 과목'), findsOneWidget);
      expect(find.text('60%'), findsOneWidget);
      expect(find.text('완료한 학습  3 / 5개'), findsOneWidget);
      expect(find.text('하루 공부 가능 시간 합계  150분'), findsOneWidget);

      // 3. 필터에서 'JSP 웹 프로그래밍' 선택
      final jspChip = find.widgetWithText(ChoiceChip, 'JSP 웹 프로그래밍');
      await tester.ensureVisible(jspChip);
      await tester.tap(jspChip);
      await tester.pumpAndSettle();

      expect(find.text('학습 진행률 · JSP 웹 프로그래밍'), findsOneWidget);
      expect(find.text('33%'), findsOneWidget);
      expect(find.text('완료한 학습  1 / 3개'), findsOneWidget);
      expect(find.text('하루 공부 가능 시간  60분'), findsOneWidget);

      // 4. 필터에서 '알고리즘' 선택
      final algoChip = find.widgetWithText(ChoiceChip, '알고리즘');
      await tester.ensureVisible(algoChip);
      await tester.tap(algoChip);
      await tester.pumpAndSettle();

      expect(find.text('학습 진행률 · 알고리즘'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('완료한 학습  2 / 2개'), findsOneWidget);
      expect(find.text('하루 공부 가능 시간  90분'), findsOneWidget);

      // 5. 체크박스 변경 시 원형 진행률 즉시 갱신 확인
      // 알고리즘의 '퀵 정렬 복습' 체크 해제 -> 1/2개 (50%)
      final quickTaskCheckbox = find.widgetWithText(
        CheckboxListTile,
        '퀵 정렬 복습',
      );
      await tester.ensureVisible(quickTaskCheckbox);
      await tester.tap(quickTaskCheckbox);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('학습 진행률 · 알고리즘'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('완료한 학습  1 / 2개'), findsOneWidget);

      // 다시 '전체' 필터 선택 -> 2/5개 (40%)
      final allChip = find.widgetWithText(ChoiceChip, '전체');
      await tester.ensureVisible(allChip);
      await tester.tap(allChip);
      await tester.pumpAndSettle();

      expect(find.text('학습 진행률 · 전체 과목'), findsOneWidget);
      expect(find.text('40%'), findsOneWidget);
      expect(find.text('완료한 학습  2 / 5개'), findsOneWidget);

      // 6. 새로고침 (앱 재실행) 후에도 데이터 정상 유지 검증
      final prefs = await SharedPreferences.getInstance();
      final savedTasksJson = prefs.getString('stepup_tasks_v2');
      expect(savedTasksJson, isNotNull);
      final List decoded = jsonDecode(savedTasksJson!);
      final updatedQuickTask = decoded.firstWhere(
        (m) => m['id'] == 'task_p_4',
      );
      expect(updatedQuickTask['done'], isFalse); // 체크 해제 상태 저장 유지 확인
    },
  );

  testWidgets(
    'StudyTimer DropdownButton stability: duplicate ID healing, item selection, start/pause/resume, session record, subject switch, task deletion, and app reload',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final javaExam = ExamInfo(
        id: 'exam_java',
        subject: '자바 프로그래밍',
        grade: 'A+',
        examDate: DateTime.now().add(const Duration(days: 7)),
        dailyStudyMinutes: 90,
        chapters: [ChapterInfo(name: '클래스', level: '보통')],
      );

      final jspExam = ExamInfo(
        id: 'exam_jsp',
        subject: 'JSP 웹 프로그래밍',
        grade: 'A',
        examDate: DateTime.now().add(const Duration(days: 14)),
        dailyStudyMinutes: 60,
        chapters: [ChapterInfo(name: '서블릿', level: '보통')],
      );

      // 실제 오류 재현: AI 추천 등으로 인해 동일한 ID('1795274151473000')를 가진 task가 중복 저장된 상태
      final duplicateId = '1795274151473000';
      final javaTask1 = StudyTask(
        id: duplicateId,
        examId: 'exam_java',
        title: '자바 기본 문법 마스터',
        minutes: 30,
      );
      final javaTask2 = StudyTask(
        id: duplicateId, // 중복 ID
        examId: 'exam_java',
        title: '객체지향 설계 5원칙',
        minutes: 45,
      );

      final jspTask = StudyTask(
        id: 'task_jsp_1',
        examId: 'exam_jsp',
        title: '서블릿 필터 구현',
        minutes: 30,
      );

      // SharedPreferences에 저장된 기존 데이터 (중복 ID 및 이전에 선택된 taskId 스냅샷 포함)
      SharedPreferences.setMockInitialValues({
        'stepup_exams_v2': jsonEncode([javaExam.toMap(), jspExam.toMap()]),
        'stepup_tasks_v2': jsonEncode([
          javaTask1.toMap(),
          javaTask2.toMap(),
          jspTask.toMap(),
        ]),
        'stepup_sessions_v1': jsonEncode([]),
        'stepup_timer_exam_java': jsonEncode({
          'seconds': 15,
          'taskId': duplicateId,
        }),
      });

      // 1. 앱 실행 (loadData 시 중복 ID 자동 치유 및 원본 데이터 유지 검증)
      await tester.pumpWidget(const StepUpApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final prefs = await SharedPreferences.getInstance();
      final healedTasksJson = prefs.getString('stepup_tasks_v2');
      expect(healedTasksJson, isNotNull);
      final List healedList = jsonDecode(healedTasksJson!);
      // 두 항목 모두 삭제되지 않고 정상 유지됨
      expect(healedList.length, 3);
      final javaTitles = healedList.map((m) => m['title']).toList();
      expect(javaTitles, contains('자바 기본 문법 마스터'));
      expect(javaTitles, contains('객체지향 설계 5원칙'));

      // 중복 ID가 치유되어 고유 ID를 갖는지 확인
      final javaIds = healedList.map((m) => m['id']).toSet();
      expect(javaIds.length, 3); // 3개 모두 고유한 ID

      // 2. 타이머 진입 시 Assertion 에러 없이 정상 오픈되는지 검증
      final startStudyBtn = find.text('공부 시작하기');
      await tester.ensureVisible(startStudyBtn);
      await tester.tap(startStudyBtn);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('자바 프로그래밍 공부 타이머'), findsOneWidget);
      expect(find.text('공부할 항목 선택 (선택 사항)'), findsOneWidget);

      // 3. 타이머 시작 -> 일시정지 -> 재시작 동작 검증
      final timerToggleBtn = find.widgetWithText(FilledButton, '다시 시작');
      await tester.tap(timerToggleBtn);
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('일시정지'), findsOneWidget);

      // 일시정지
      await tester.tap(find.widgetWithText(FilledButton, '일시정지'));
      await tester.pump();
      expect(find.text('다시 시작'), findsOneWidget);

      // 재시작
      await tester.tap(find.widgetWithText(FilledButton, '다시 시작'));
      await tester.pump();
      expect(find.text('일시정지'), findsOneWidget);

      // 4. 공부 종료 및 기록 저장
      final finishBtn = find.widgetWithText(OutlinedButton, '공부 종료 및 기록 저장');
      await tester.tap(finishBtn);
      await tester.pumpAndSettle();

      // 홈 화면으로 복귀 확인
      expect(find.text('자바 프로그래밍 공부 타이머'), findsNothing);
      expect(find.text('오늘의 공부를 시작해 봐요!'), findsOneWidget);

      // 공부 기록 세션 저장 확인
      final savedSessionsJson = prefs.getString('stepup_sessions_v1');
      expect(savedSessionsJson, isNotNull);
      final List sessions = jsonDecode(savedSessionsJson!);
      expect(sessions.length, 1);
      expect(sessions.first['examId'], 'exam_java');

      // 5. 자바에서 JSP로 과목 전환 -> 타이머 진입 검증
      final jspExamTile = find.widgetWithText(ListTile, 'JSP 웹 프로그래밍');
      await tester.ensureVisible(jspExamTile);
      await tester.tap(jspExamTile);
      await tester.pumpAndSettle();

      await tester.ensureVisible(startStudyBtn);
      await tester.tap(startStudyBtn);
      await tester.pumpAndSettle();

      expect(find.text('JSP 웹 프로그래밍 공부 타이머'), findsOneWidget);
      expect(find.text('자유 공부'), findsWidgets);
      expect(tester.takeException(), isNull);

      // 뒤로가기
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // 6. 공부 항목 삭제 후 타이머 재진입 검증
      final deleteStudyTaskBtn = find.byTooltip('항목 삭제').first;
      await tester.ensureVisible(deleteStudyTaskBtn);
      await tester.tap(deleteStudyTaskBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // 타이머 재진입
      await tester.ensureVisible(startStudyBtn);
      await tester.tap(startStudyBtn);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('JSP 웹 프로그래밍 공부 타이머'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // 7. 앱 새로고침(재실행) 후 타이머 진입 검증
      await tester.pumpWidget(const StepUpApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      await tester.ensureVisible(startStudyBtn);
      await tester.tap(startStudyBtn);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('JSP 웹 프로그래밍 공부 타이머'), findsOneWidget);
    },
  );

  testWidgets(
    'StudyTimer independent task time tracking, switching, non-overlapping total, and sessions recording',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final exam = ExamInfo(
        id: 'exam_thread_swing',
        subject: '고급 자바 프로그래밍',
        grade: 'A+',
        examDate: DateTime.now().add(const Duration(days: 10)),
        dailyStudyMinutes: 120,
        chapters: [ChapterInfo(name: '멀티스레드', level: '어려움')],
      );

      final taskThread = StudyTask(
        id: 'task_thread',
        examId: 'exam_thread_swing',
        title: '스레드 동기화',
        minutes: 40,
      );

      final taskSwing = StudyTask(
        id: 'task_swing',
        examId: 'exam_thread_swing',
        title: 'Swing UI 컴포넌트',
        minutes: 30,
      );

      SharedPreferences.setMockInitialValues({
        'stepup_exams_v2': jsonEncode([exam.toMap()]),
        'stepup_tasks_v2': jsonEncode([taskThread.toMap(), taskSwing.toMap()]),
        'stepup_sessions_v1': jsonEncode([]),
      });

      await tester.pumpWidget(const StepUpApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // 1. 타이머 진입
      final startStudyBtn = find.text('공부 시작하기');
      await tester.ensureVisible(startStudyBtn);
      await tester.tap(startStudyBtn);
      await tester.pumpAndSettle();

      expect(find.text('고급 자바 프로그래밍 공부 타이머'), findsOneWidget);
      expect(find.text('00:00:00'), findsOneWidget);

      // 타이머 상태 인스턴스 획득
      final dynamic timerState = tester.state(find.byType(StudyTimerPage));

      // 2. '스레드 동기화' 항목 선택
      timerState.switchTask('task_thread');
      await tester.pump();
      expect(find.text('00:00:00'), findsOneWidget);

      // 10초 공부 시뮬레이션
      timerState.setState(() {
        timerState.taskAccumulatedSeconds['task_thread'] = 10;
      });
      await tester.pump();
      expect(find.text('00:00:10'), findsOneWidget);

      // 3. 'Swing UI 컴포넌트' 항목으로 전환
      // 항목 변경 시 이전 항목의 10초가 섞이지 않고 0초부터 시작해야 함!
      timerState.switchTask('task_swing');
      await tester.pump();
      expect(find.text('00:00:00'), findsOneWidget);
      expect(timerState.running, isFalse);

      // Swing 5초 공부 시뮬레이션
      timerState.setState(() {
        timerState.taskAccumulatedSeconds['task_swing'] = 5;
      });
      await tester.pump();
      expect(find.text('00:00:05'), findsOneWidget);

      // 4. 다시 '스레드 동기화' 항목으로 복귀
      // 이전에 공부했던 10초부터 이어서 표시되어야 함!
      timerState.switchTask('task_thread');
      await tester.pump();
      expect(find.text('00:00:10'), findsOneWidget);

      // 5초 추가 공부 시뮬레이션 (10초 + 5초 = 15초)
      timerState.setState(() {
        timerState.taskAccumulatedSeconds['task_thread'] = 15;
      });
      await tester.pump();
      expect(find.text('00:00:15'), findsOneWidget);

      // 5. '자유 공부'로 전환
      timerState.switchTask(null);
      await tester.pump();
      expect(find.text('00:00:00'), findsOneWidget);

      // 자유 공부 7초 시뮬레이션
      timerState.setState(() {
        timerState.taskAccumulatedSeconds[''] = 7;
      });
      await tester.pump();
      expect(find.text('00:00:07'), findsOneWidget);

      // 6. 공부 종료 및 기록 저장
      final finishBtn = find.widgetWithText(OutlinedButton, '공부 종료 및 기록 저장');
      await tester.tap(finishBtn);
      await tester.pumpAndSettle();

      // 홈 화면으로 복귀 확인
      expect(find.text('오늘의 공부를 시작해 봐요!'), findsOneWidget);

      // 7. 기록 검증: 각 항목의 실제 공부 시간만 중복 없이 저장되었는지 확인
      final prefs = await SharedPreferences.getInstance();
      final savedSessionsJson = prefs.getString('stepup_sessions_v1');
      expect(savedSessionsJson, isNotNull);
      final List recordedSessions = jsonDecode(savedSessionsJson!);

      // 스레드, Swing, 자유공부 총 3개 세션 저장 확인
      expect(recordedSessions.length, 3);

      final threadSession = recordedSessions.firstWhere(
        (s) => s['taskId'] == 'task_thread',
      );
      expect(threadSession['seconds'], 15); // 스레드 총 15초

      final swingSession = recordedSessions.firstWhere(
        (s) => s['taskId'] == 'task_swing',
      );
      expect(swingSession['seconds'], 5); // Swing 총 5초

      final freeSession = recordedSessions.firstWhere(
        (s) => s['taskId'] == null,
      );
      expect(freeSession['seconds'], 7); // 자유 공부 총 7초

      // 총 공부 시간 합계: 15 + 5 + 7 = 27초 (중복 0초)
      final totalRecorded = recordedSessions.fold<int>(
        0,
        (sum, s) => sum + (s['seconds'] as int),
      );
      expect(totalRecorded, 27);
    },
  );

  testWidgets(
    'Subject study time bar graph in records tab: relative calculation, 0 min display, deletion update, empty state, and no overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final exam1 = ExamInfo(
        id: 'exam_os',
        subject: '운영체제',
        grade: 'A+',
        examDate: DateTime.now().add(const Duration(days: 5)),
        dailyStudyMinutes: 120,
        chapters: [ChapterInfo(name: '프로세스', level: '보통')],
      );

      final exam2 = ExamInfo(
        id: 'exam_ds',
        subject: '자료구조',
        grade: 'A',
        examDate: DateTime.now().add(const Duration(days: 8)),
        dailyStudyMinutes: 90,
        chapters: [ChapterInfo(name: '트리', level: '쉬움')],
      );

      final exam3 = ExamInfo(
        id: 'exam_net',
        subject: '컴퓨터네트워크',
        grade: 'A',
        examDate: DateTime.now().add(const Duration(days: 12)),
        dailyStudyMinutes: 60,
        chapters: [ChapterInfo(name: '라우팅', level: '보통')],
      );

      // 운영체제: 1800초 + 1800초 = 3600초 (1시간)
      // 자료구조: 1800초 (30분)
      // 컴퓨터네트워크: 0초 (0분)
      final session1 = StudySession(
        id: 'session_1',
        examId: 'exam_os',
        taskId: null,
        endedAt: DateTime.now().subtract(const Duration(hours: 2)),
        seconds: 1800,
      );
      final session2 = StudySession(
        id: 'session_2',
        examId: 'exam_os',
        taskId: null,
        endedAt: DateTime.now().subtract(const Duration(hours: 1)),
        seconds: 1800,
      );
      final session3 = StudySession(
        id: 'session_3',
        examId: 'exam_ds',
        taskId: null,
        endedAt: DateTime.now().subtract(const Duration(minutes: 30)),
        seconds: 1800,
      );

      SharedPreferences.setMockInitialValues({
        'stepup_exams_v2': jsonEncode([
          exam1.toMap(),
          exam2.toMap(),
          exam3.toMap(),
        ]),
        'stepup_tasks_v2': jsonEncode([]),
        'stepup_sessions_v1': jsonEncode([
          session1.toMap(),
          session2.toMap(),
          session3.toMap(),
        ]),
      });

      await tester.pumpWidget(const StepUpApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // 1. '공부 기록' 탭으로 이동
      final recordsNav = find.text('공부 기록');
      await tester.tap(recordsNav);
      await tester.pumpAndSettle();

      // '과목별 공부 시간' 카드 확인
      expect(find.text('과목별 공부 시간'), findsOneWidget);
      expect(find.text('최다: 1시간'), findsOneWidget);

      // 과목명 및 누적 시간 표시 확인
      expect(find.text('운영체제'), findsWidgets);
      expect(find.text('1시간'), findsOneWidget);

      expect(find.text('자료구조'), findsWidgets);
      expect(find.text('30분'), findsOneWidget);

      // 공부 시간이 0인 과목도 0분으로 표시 확인
      expect(find.text('컴퓨터네트워크'), findsWidgets);
      expect(find.text('0분'), findsOneWidget);

      // 2. 공부 기록 삭제 시 그래프 실시간 갱신 검증
      // sessions.reversed의 첫 번째(자료구조 세션) 삭제
      final deleteSessionBtn = find.byTooltip('기록 삭제').first;
      await tester.tap(deleteSessionBtn);
      await tester.pumpAndSettle();

      // 자료구조가 30분 -> 0분이 되고, 운영체제(1시간)는 유지
      expect(find.text('최다: 1시간'), findsOneWidget);
      expect(find.text('1시간'), findsOneWidget);
      expect(find.text('0분'), findsNWidgets(2)); // 자료구조, 네트워크

      // 운영체제의 세션 하나 추가 삭제
      await tester.tap(find.byTooltip('기록 삭제').first);
      await tester.pumpAndSettle();

      // 이제 운영체제가 1시간 -> 30분으로 줄어들고 최다는 30분이 됨
      expect(find.text('최다: 30분'), findsOneWidget);
      expect(find.text('30분'), findsOneWidget);
      expect(find.text('0분'), findsNWidgets(2));

      // 3. 기록이 아예 없는 상태 검증
      // 마지막 남은 세션 마저 삭제
      await tester.tap(find.byTooltip('기록 삭제').first);
      await tester.pumpAndSettle();

      expect(
        find.text('아직 기록된 공부 시간이 없어요. 타이머로 공부를 시작해 보세요!'),
        findsOneWidget,
      );
      // 세 과목 모두 0분으로 표시
      expect(find.text('0분'), findsNWidgets(3));

      // 4. 모바일 좁은 화면(360x640) 오버플로 검증
      tester.view.physicalSize = const Size(360, 640);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Records tab study progress card exam selection: all subjects default, specific exam selection, task done calculation, session independence, and no overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final exam1 = ExamInfo(
        id: 'exam_os',
        subject: '운영체제',
        grade: 'A+',
        examDate: DateTime.now().add(const Duration(days: 5)),
        dailyStudyMinutes: 120,
        chapters: [ChapterInfo(name: '프로세스', level: '보통')],
      );

      final exam2 = ExamInfo(
        id: 'exam_ds',
        subject: '자료구조',
        grade: 'A',
        examDate: DateTime.now().add(const Duration(days: 8)),
        dailyStudyMinutes: 90,
        chapters: [ChapterInfo(name: '트리', level: '쉬움')],
      );

      // exam1: 2 tasks, 1 done (50%)
      final task1 = StudyTask(
        id: 'task_os_1',
        examId: 'exam_os',
        title: '프로세스 제어 블록',
        minutes: 40,
        done: true,
      );
      final task2 = StudyTask(
        id: 'task_os_2',
        examId: 'exam_os',
        title: 'CPU 스케줄링',
        minutes: 50,
        done: false,
      );

      // exam2: 3 tasks, 2 done (67%)
      final task3 = StudyTask(
        id: 'task_ds_1',
        examId: 'exam_ds',
        title: '이진 탐색 트리',
        minutes: 30,
        done: true,
      );
      final task4 = StudyTask(
        id: 'task_ds_2',
        examId: 'exam_ds',
        title: 'AVL 트리',
        minutes: 30,
        done: true,
      );
      final task5 = StudyTask(
        id: 'task_ds_3',
        examId: 'exam_ds',
        title: '그래프 순회',
        minutes: 40,
        done: false,
      );

      final session1 = StudySession(
        id: 'session_1',
        examId: 'exam_os',
        taskId: 'task_os_1',
        endedAt: DateTime.now().subtract(const Duration(hours: 1)),
        seconds: 1800,
      );

      SharedPreferences.setMockInitialValues({
        'stepup_exams_v2': jsonEncode([exam1.toMap(), exam2.toMap()]),
        'stepup_tasks_v2': jsonEncode([
          task1.toMap(),
          task2.toMap(),
          task3.toMap(),
          task4.toMap(),
          task5.toMap(),
        ]),
        'stepup_sessions_v1': jsonEncode([session1.toMap()]),
      });

      await tester.pumpWidget(const StepUpApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // 1. '공부 기록' 탭으로 이동
      final recordsNav = find.text('공부 기록');
      await tester.tap(recordsNav);
      await tester.pumpAndSettle();

      // 기본값: '전체 과목'
      // 전체 과목 타이틀 및 문구 확인
      expect(find.text('학습 진행률 · 전체 과목'), findsOneWidget);
      expect(find.text('완료한 학습  3 / 5개'), findsOneWidget);
      expect(find.text('60%'), findsOneWidget);
      expect(find.text('하루 공부 가능 시간 합계  210분'), findsOneWidget);
      expect(find.text('전체 등록 과목의 종합 항목 완료율이에요.'), findsOneWidget);

      // 2. 드롭다운에서 '운영체제' 선택
      final dropdown = find.byKey(const ValueKey('records_progress_dropdown'));
      expect(dropdown, findsOneWidget);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();

      // 드롭다운 팝업에서 '운영체제' 클릭
      await tester.tap(find.text('운영체제').last);
      await tester.pumpAndSettle();

      // 운영체제 기준 갱신 확인 (1 / 2개 = 50%)
      expect(find.text('학습 진행률 · 운영체제'), findsOneWidget);
      expect(find.text('완료한 학습  1 / 2개'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('하루 공부 가능 시간  120분'), findsOneWidget);
      expect(find.text('운영체제의 전체 항목 완료율이에요.'), findsOneWidget);

      // 3. 드롭다운에서 '자료구조' 선택
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('자료구조').last);
      await tester.pumpAndSettle();

      // 자료구조 기준 갱신 확인 (2 / 3개 = 67%)
      expect(find.text('학습 진행률 · 자료구조'), findsOneWidget);
      expect(find.text('완료한 학습  2 / 3개'), findsOneWidget);
      expect(find.text('67%'), findsOneWidget);
      expect(find.text('하루 공부 가능 시간  90분'), findsOneWidget);
      expect(find.text('자료구조의 전체 항목 완료율이에요.'), findsOneWidget);

      // 4. 다시 '전체 과목'으로 전환
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('전체 과목').last);
      await tester.pumpAndSettle();

      expect(find.text('학습 진행률 · 전체 과목'), findsOneWidget);
      expect(find.text('완료한 학습  3 / 5개'), findsOneWidget);
      expect(find.text('60%'), findsOneWidget);

      // 5. 실제 공부 시간(StudySession) 추가/삭제가 완료율에 영향 주지 않는지 확인
      final deleteSessionBtn = find.byTooltip('기록 삭제').first;
      await tester.tap(deleteSessionBtn);
      await tester.pumpAndSettle();

      // 세션은 삭제되었지만 완료율은 여전히 3 / 5개 (60%)로 불변
      expect(find.text('완료한 학습  3 / 5개'), findsOneWidget);
      expect(find.text('60%'), findsOneWidget);

      // 6. 다른 탭으로 이동 후 다시 '공부 기록' 탭으로 돌아왔을 때 기본값 '전체 과목'으로 초기화 검증
      // 먼저 '자료구조'로 변경
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('자료구조').last);
      await tester.pumpAndSettle();
      expect(find.text('학습 진행률 · 자료구조'), findsOneWidget);

      // '홈' 탭 클릭
      await tester.tap(find.text('홈'));
      await tester.pumpAndSettle();

      // 다시 '공부 기록' 탭 클릭
      await tester.tap(find.text('공부 기록'));
      await tester.pumpAndSettle();

      // 기본값 '전체 과목'으로 리셋되었는지 확인
      expect(find.text('학습 진행률 · 전체 과목'), findsOneWidget);

      // 7. 모바일 좁은 화면(360x640) 오버플로 검증
      tester.view.physicalSize = const Size(360, 640);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    },
  );
}
