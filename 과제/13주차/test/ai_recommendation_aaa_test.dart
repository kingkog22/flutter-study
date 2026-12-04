import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:step_up/ai_study_recommendation_dialog.dart';
import 'package:step_up/ai_study_recommendation_model.dart';
import 'package:step_up/exam_form_page.dart';
import 'package:step_up/gemini_proxy_service.dart';
import 'package:step_up/main.dart';

/// 테스트 전용 Mock HTTP 응답 생성 헬퍼 (실제 API 키 및 네트워크 미사용)
http.Response _buildMockProxyJsonResponse(Map<String, dynamic> answerPayload) {
  final body = jsonEncode({
    'service': 'StepUp Mock Proxy',
    'status': 'success',
    'model': 'mock-model',
    'answer': jsonEncode(answerPayload),
  });
  return http.Response.bytes(
    utf8.encode(body),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  group('13주차 대표 AAA 테스트 및 2차 검사 보완 테스트', () {
    testWidgets(
      '대표 AAA 테스트: AI 추천 공부 항목 3개 중 선택한 2개만 실제 공부 목록에 등록되고 기존 항목 유지 및 과목 연결 검증',
      (WidgetTester tester) async {
        // Arrange (준비): 시험 2개, 기존 공부 항목 1개, Mock AI 응답 3개 준비 (실제 API/토큰 미사용)
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final examOs = ExamInfo(
          id: 'exam_os',
          subject: '운영체제',
          grade: 'A+',
          examDate: DateTime.now().add(const Duration(days: 7)),
          dailyStudyMinutes: 120,
          chapters: [
            ChapterInfo(name: '프로세스 동기화', level: '어려움'),
            ChapterInfo(name: '가상 메모리', level: '보통'),
            ChapterInfo(name: '파일 시스템', level: '잘 알고 있음'),
          ],
        );
        final examDs = ExamInfo(
          id: 'exam_ds',
          subject: '자료구조',
          grade: 'A0',
          examDate: DateTime.now().add(const Duration(days: 10)),
          dailyStudyMinutes: 90,
          chapters: [ChapterInfo(name: '이진 탐색 트리', level: '보통')],
        );
        final existingTask = StudyTask(
          id: 'existing_os_1',
          examId: 'exam_os',
          title: '교착 상태 4가지 조건 정리',
          minutes: 30,
          done: false,
        );

        SharedPreferences.setMockInitialValues({
          'stepup_exams_v2': jsonEncode([examOs.toMap(), examDs.toMap()]),
          'stepup_tasks_v2': jsonEncode([existingTask.toMap()]),
          'stepup_sessions_v1': jsonEncode([]),
        });

        final mockClient = MockClient((req) async {
          return _buildMockProxyJsonResponse({
            'generalStrategy':
                '어려움 단원은 기초 개념과 예제 중심으로, 잘 알고 있음 단원은 실전 응용으로 배분하세요.',
            'chapterTips': [
              {
                'chapterName': '프로세스 동기화',
                'tip': '세마포어와 뮤텍스의 차이를 예제로 비교하세요.',
              },
            ],
            'recommendedTasks': [
              {
                'title': '세마포어 기초 개념과 생산자-소비자 예제 풀이',
                'minutes': 45,
                'reason': '이해도 어려움 단원 기초 개념·예제 집중 공략',
                'chapterName': '프로세스 동기화',
              },
              {
                'title': 'LRU 페이지 교체 유형별 계산 문제 5문항',
                'minutes': 30,
                'reason': '이해도 보통 단원 핵심 개념 복습 및 유형 연습',
                'chapterName': '가상 메모리',
              },
              {
                'title': '파일 시스템 아이노드 실전 응용 서술형 연습',
                'minutes': 30,
                'reason': '이해도 잘 알고 있음 단원 실전 마무리',
                'chapterName': '파일 시스템',
              },
            ],
          });
        });

        final mockProxyService = GeminiProxyService(
          client: mockClient,
          tokenProvider: MemoryTokenProvider('mock_only_token'),
        );

        await tester.pumpWidget(StepUpApp(proxyService: mockProxyService));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // Act (실행): AI 추천 실행 -> 3개 중 1개 해제하여 2개만 선택 -> 선택한 항목 추가 클릭
        final aiBtn = find.text('AI 추천받기');
        await tester.ensureVisible(aiBtn);
        await tester.tap(aiBtn);
        await tester.pumpAndSettle();

        expect(find.text('AI 맞춤형 공부 계획 추천'), findsOneWidget);
        expect(find.text('선택 3개 · 총 105분'), findsOneWidget);

        // 3번째 항목 선택 해제 -> 2개만 선택 상태 유지
        final unselectedItem = find.text('파일 시스템 아이노드 실전 응용 서술형 연습');
        await tester.ensureVisible(unselectedItem);
        await tester.tap(unselectedItem);
        await tester.pumpAndSettle();

        expect(find.text('선택 2개 · 총 75분'), findsOneWidget);

        final addBtn = find.text('선택한 항목 추가하기 (2개)');
        await tester.tap(addBtn);
        await tester.pumpAndSettle();

        // Assert (검증): 선택 2개 추가, 미선택 1개 미추가, 기존 항목 유지, 과목 연결 정확성 검증
        expect(find.text('2개의 AI 추천 항목이 공부 목록에 추가되었습니다.'), findsOneWidget);
        expect(find.text('교착 상태 4가지 조건 정리'), findsOneWidget);
        expect(find.text('세마포어 기초 개념과 생산자-소비자 예제 풀이'), findsOneWidget);
        expect(find.text('LRU 페이지 교체 유형별 계산 문제 5문항'), findsOneWidget);
        expect(find.text('파일 시스템 아이노드 실전 응용 서술형 연습'), findsNothing);

        // 저장된 데이터의 과목 연결(examId) 검증
        final prefs = await SharedPreferences.getInstance();
        final savedTasks = (jsonDecode(prefs.getString('stepup_tasks_v2')!)
                as List)
            .map((e) => StudyTask.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList();

        expect(savedTasks.length, 3);
        expect(savedTasks.every((t) => t.examId == 'exam_os'), isTrue);
        expect(
          savedTasks.any((t) => t.title == '파일 시스템 아이노드 실전 응용 서술형 연습'),
          isFalse,
        );

        // 다른 과목(자료구조)으로 전환 시 추가된 운영체제 항목이 섞이지 않음 검증
        final dsTile = find.widgetWithText(ListTile, '자료구조');
        await tester.ensureVisible(dsTile);
        await tester.tap(dsTile);
        await tester.pumpAndSettle();

        expect(find.text('세마포어 기초 개념과 생산자-소비자 예제 풀이'), findsNothing);
        expect(
          find.text('아직 공부할 항목이 없어요. AI 추천을 받거나 직접 추가해 보세요.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'AAA 테스트: AI 추천으로 등록된 공부 항목이 Mock SharedPreferences에 저장되고 앱 재로딩 후에도 유지되는지 검증',
      (WidgetTester tester) async {
        // Arrange
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final exam = ExamInfo(
          id: 'exam_persist',
          subject: '데이터베이스',
          grade: 'A+',
          examDate: DateTime.now().add(const Duration(days: 6)),
          dailyStudyMinutes: 90,
          chapters: [ChapterInfo(name: '정규화', level: '어려움')],
        );
        final existing = StudyTask(
          id: 'existing_db_1',
          examId: 'exam_persist',
          title: 'ER 다이어그램 기본 기호 복습',
          minutes: 30,
          done: false,
        );

        SharedPreferences.setMockInitialValues({
          'stepup_exams_v2': jsonEncode([exam.toMap()]),
          'stepup_tasks_v2': jsonEncode([existing.toMap()]),
          'stepup_sessions_v1': jsonEncode([]),
        });

        final mockClient = MockClient((req) async {
          return _buildMockProxyJsonResponse({
            'generalStrategy': '정규화 기초 개념부터 단계별 예제로 익히세요.',
            'chapterTips': const [],
            'recommendedTasks': [
              {
                'title': '1NF~BCNF 단계별 분해 예제 3문제 풀이',
                'minutes': 45,
                'reason': '어려움 단원 기초 예제 집중',
                'chapterName': '정규화',
              },
              {
                'title': '함수 종속성 및 후보키 도출 연습',
                'minutes': 30,
                'reason': '정규화 핵심 전제 개념',
                'chapterName': '정규화',
              },
            ],
          });
        });

        final mockProxy = GeminiProxyService(
          client: mockClient,
          tokenProvider: MemoryTokenProvider('mock_only_token'),
        );

        await tester.pumpWidget(
          StepUpApp(key: const ValueKey('app_before_reload'), proxyService: mockProxy),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // Act: AI 추천 항목 2개 등록 후 앱을 새로 마운트하여 재로딩 시뮬레이션
        final aiBtn = find.text('AI 추천받기');
        await tester.ensureVisible(aiBtn);
        await tester.tap(aiBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.text('선택한 항목 추가하기 (2개)'));
        await tester.pumpAndSettle();

        // 앱 재실행(새 Key로 트리 재구성)
        await tester.pumpWidget(
          StepUpApp(key: const ValueKey('app_after_reload'), proxyService: mockProxy),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // Assert: 재로딩 후에도 기존 1개 + 신규 2개 모두 유지되고 ID 중복이 없음
        expect(find.text('ER 다이어그램 기본 기호 복습'), findsOneWidget);
        expect(find.text('1NF~BCNF 단계별 분해 예제 3문제 풀이'), findsOneWidget);
        expect(find.text('함수 종속성 및 후보키 도출 연습'), findsOneWidget);

        final prefs = await SharedPreferences.getInstance();
        final reloadedTasks = (jsonDecode(prefs.getString('stepup_tasks_v2')!)
                as List)
            .map((e) => StudyTask.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList();
        final uniqueIds = reloadedTasks.map((t) => t.id).toSet();

        expect(reloadedTasks.length, 3);
        expect(uniqueIds.length, 3);
      },
    );

    testWidgets(
      'AAA 테스트: 실제 앱 등록 흐름에서 기존 공부 항목과 중복된 AI 추천 항목이 차단되고 신규 항목만 등록되는지 검증',
      (WidgetTester tester) async {
        // Arrange
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final exam = ExamInfo(
          id: 'exam_dup',
          subject: '알고리즘',
          grade: 'A+',
          examDate: DateTime.now().add(const Duration(days: 5)),
          dailyStudyMinutes: 90,
          chapters: [ChapterInfo(name: '동적 계획법', level: '어려움')],
        );
        final existing = StudyTask(
          id: 'existing_dp_1',
          examId: 'exam_dup',
          title: 'DP 배낭 문제 점화식 정리',
          minutes: 30,
          done: false,
        );

        SharedPreferences.setMockInitialValues({
          'stepup_exams_v2': jsonEncode([exam.toMap()]),
          'stepup_tasks_v2': jsonEncode([existing.toMap()]),
          'stepup_sessions_v1': jsonEncode([]),
        });

        final mockClient = MockClient((req) async {
          return _buildMockProxyJsonResponse({
            'generalStrategy': '기초 점화식 예제를 중심으로 반복하세요.',
            'chapterTips': const [],
            'recommendedTasks': [
              {
                'title': '  dp 배낭 문제 점화식 정리  ',
                'minutes': 30,
                'reason': '기존 항목과 대소문자·공백만 다른 중복',
                'chapterName': '동적 계획법',
              },
              {
                'title': 'LCS 최장 공통 부분 수열 표 작성 예제',
                'minutes': 45,
                'reason': '신규 추천 항목',
                'chapterName': '동적 계획법',
              },
            ],
          });
        });

        final mockProxy = GeminiProxyService(
          client: mockClient,
          tokenProvider: MemoryTokenProvider('mock_only_token'),
        );

        await tester.pumpWidget(StepUpApp(proxyService: mockProxy));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // Act
        final aiBtn = find.text('AI 추천받기');
        await tester.ensureVisible(aiBtn);
        await tester.tap(aiBtn);
        await tester.pumpAndSettle();

        // 파싱 단계에서 중복 항목은 자동 제외되고 신규 1개만 노출됨
        expect(find.text('선택한 항목 추가하기 (1개)'), findsOneWidget);
        await tester.tap(find.text('선택한 항목 추가하기 (1개)'));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('DP 배낭 문제 점화식 정리'), findsOneWidget);
        expect(find.text('LCS 최장 공통 부분 수열 표 작성 예제'), findsOneWidget);

        final prefs = await SharedPreferences.getInstance();
        final savedTasks = (jsonDecode(prefs.getString('stepup_tasks_v2')!)
                as List)
            .map((e) => StudyTask.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList();

        expect(savedTasks.length, 2);
      },
    );

    test(
      'AAA 단위 테스트: 단원별 이해도(어려움/보통/잘 알고 있음)별 학습 방식 지시가 프롬프트에 포함되는지 검증',
      () {
        // Arrange
        final exam = ExamInfo(
          id: 'exam_prompt_level',
          subject: '컴퓨터네트워크',
          grade: 'A+',
          examDate: DateTime(2026, 12, 15),
          dailyStudyMinutes: 120,
          chapters: [
            ChapterInfo(name: '혼잡 제어', level: '어려움'),
            ChapterInfo(name: '라우팅 프로토콜', level: '보통'),
            ChapterInfo(name: 'HTTP 기초', level: '잘 알고 있음'),
          ],
        );

        // Act
        final prompt = AiStudyRecommendation.buildStructuredExamPrompt(
          exam: exam,
          daysLeft: 10,
        );

        // Assert
        expect(prompt, contains('기초 개념과 예제 중심'));
        expect(prompt, contains('핵심 개념 복습과 유형별 문제 중심'));
        expect(prompt, contains('응용 및 실전 연습 중심'));
      },
    );

    testWidgets(
      '동일 조건 재검사: 모바일 360px 화면에서 하루 공부 가능 시간 초과 배지 표시 시 오버플로 없음 검증',
      (WidgetTester tester) async {
        // Arrange
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final exam = ExamInfo(
          id: 'exam_overflow_360',
          subject: '운영체제',
          grade: 'A+',
          examDate: DateTime.now().add(const Duration(days: 5)),
          dailyStudyMinutes: 60,
          chapters: [ChapterInfo(name: '프로세스 동기화', level: '어려움')],
        );

        final recommendation = AiStudyRecommendation(
          targetExamId: exam.id,
          generalStrategy: '어려움 단원 기초 개념부터 차근차근 정리하세요.',
          chapterTips: const [
            ChapterStudyTip(
              chapterName: '프로세스 동기화',
              tip: '뮤텍스와 세마포어 개념을 예제로 비교하세요.',
            ),
          ],
          recommendedTasks: [
            AiRecommendedTask(
              title: '뮤텍스·세마포어 기초 개념과 예제 비교 정리',
              minutes: 45,
              reason: '이해도 어려움 단원 집중 보강',
              chapterName: '프로세스 동기화',
              isSelected: true,
            ),
            AiRecommendedTask(
              title: '임계 영역 해결 조건 3가지 예제 풀이',
              minutes: 45,
              reason: '기초 원리 확인',
              chapterName: '프로세스 동기화',
              isSelected: true,
            ),
          ],
        );

        // Act
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AiStudyRecommendationDialog(
                exam: exam,
                daysLeft: 5,
                proxyService: GeminiProxyService(),
                prompt: 'dummy',
                existingTaskTitles: const [],
                initialRecommendation: recommendation,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('선택 2개 · 총 90분'), findsOneWidget);
        expect(find.text('하루 공부 가능 시간 초과'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '동일 조건 재검사: 모바일 375px 화면에서 하루 공부 가능 시간 초과 배지 표시 시 오버플로 없음 검증',
      (WidgetTester tester) async {
        // Arrange
        tester.view.physicalSize = const Size(375, 667);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final exam = ExamInfo(
          id: 'exam_overflow_375',
          subject: '운영체제',
          grade: 'A+',
          examDate: DateTime.now().add(const Duration(days: 5)),
          dailyStudyMinutes: 60,
          chapters: [ChapterInfo(name: '프로세스 동기화', level: '어려움')],
        );

        final recommendation = AiStudyRecommendation(
          targetExamId: exam.id,
          generalStrategy: '어려움 단원 기초 개념부터 차근차근 정리하세요.',
          chapterTips: const [],
          recommendedTasks: [
            AiRecommendedTask(
              title: '뮤텍스·세마포어 기초 개념과 예제 비교 정리',
              minutes: 45,
              reason: '이해도 어려움 단원 집중 보강',
              chapterName: '프로세스 동기화',
              isSelected: true,
            ),
            AiRecommendedTask(
              title: '임계 영역 해결 조건 3가지 예제 풀이',
              minutes: 45,
              reason: '기초 원리 확인',
              chapterName: '프로세스 동기화',
              isSelected: true,
            ),
          ],
        );

        // Act
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AiStudyRecommendationDialog(
                exam: exam,
                daysLeft: 5,
                proxyService: GeminiProxyService(),
                prompt: 'dummy',
                existingTaskTitles: const [],
                initialRecommendation: recommendation,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('선택 2개 · 총 90분'), findsOneWidget);
        expect(find.text('하루 공부 가능 시간 초과'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '동일 조건 재검사: HTTP 401 인증 실패 시 잘못된 메모리 토큰 초기화 및 재인증 안내 버튼 표시 검증',
      (WidgetTester tester) async {
        // Arrange
        final tokenProvider = MemoryTokenProvider('invalid_mock_token');
        final mockClient = MockClient(
          (req) async => http.Response(
            jsonEncode({'error': 'Unauthorized'}),
            401,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        );
        final proxyService = GeminiProxyService(
          client: mockClient,
          tokenProvider: tokenProvider,
        );
        final exam = ExamInfo(
          id: 'exam_401',
          subject: '자료구조',
          grade: 'A+',
          examDate: DateTime.now().add(const Duration(days: 3)),
          dailyStudyMinutes: 90,
          chapters: [ChapterInfo(name: '그래프', level: '보통')],
        );

        // Act
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AiStudyRecommendationDialog(
                exam: exam,
                daysLeft: 3,
                proxyService: proxyService,
                prompt: 'mock_prompt_401',
                existingTaskTitles: const [],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Assert
        expect(find.textContaining('인증에 실패했습니다(401)'), findsOneWidget);
        expect(find.text('토큰 다시 입력'), findsOneWidget);
        expect(tokenProvider.getToken(), isNull);
      },
    );
  });
}
