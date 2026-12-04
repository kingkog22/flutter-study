import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:step_up/ai_study_recommendation_model.dart';
import 'package:step_up/exam_form_page.dart';

void main() {
  group('AiStudyRecommendation 모델 및 JSON 파서 단위 테스트', () {
    final sampleExam = ExamInfo(
      id: 'exam_os_1',
      subject: '운영체제',
      grade: 'A+',
      examDate: DateTime(2026, 12, 10),
      dailyStudyMinutes: 120,
      chapters: [
        ChapterInfo(name: '프로세스 동기화', level: '어려움'),
        ChapterInfo(name: '가상 메모리', level: '보통'),
        ChapterInfo(name: '파일 시스템', level: '잘 알고 있음'),
      ],
    );

    test('1. 프롬프트 생성기: 시험 정보, 단원별 이해도, 작성 원칙, JSON 포맷 포함 검증', () {
      final prompt = AiStudyRecommendation.buildStructuredExamPrompt(
        exam: sampleExam,
        daysLeft: 14,
        existingTaskTitles: ['기존 과제 1'],
      );

      expect(prompt, contains('운영체제'));
      expect(prompt, contains('목표 학점: A+'));
      expect(prompt, contains('D-14'));
      expect(prompt, contains('120분'));
      expect(prompt, contains('단원명: "프로세스 동기화", 현재 이해도: [어려움]'));
      expect(prompt, contains('단원명: "가상 메모리", 현재 이해도: [보통]'));
      expect(prompt, contains('단원명: "파일 시스템", 현재 이해도: [잘 알고 있음]'));
      expect(prompt, contains('기존 과제 1'));
      expect(prompt, contains('"generalStrategy"'));
      expect(prompt, contains('"recommendedTasks"'));
      expect(prompt, contains('15, 30, 45, 60, 90, 120'));
    });

    test('2. 정상 JSON 응답 파싱 및 필드 검증', () {
      final rawJson = '''
      {
        "generalStrategy": "목표 학점이 A+이므로 '어려움'으로 표시한 동기화 단원에 시간을 우선 투자하세요.",
        "chapterTips": [
          { "chapterName": "프로세스 동기화", "tip": "세마포어와 뮤텍스의 차이점과 임계 영역 문제를 코드로 이해하세요." },
          { "chapterName": "가상 메모리", "tip": "LRU와 FIFO 페이지 교체 알고리즘 동작을 직접 표로 그리며 연습하세요." }
        ],
        "recommendedTasks": [
          {
            "title": "세마포어 생산자-소비자 문제 의사코드 분석 및 손코딩",
            "minutes": 45,
            "reason": "이해도 '어려움' 핵심 빈출 유형 공략",
            "chapterName": "프로세스 동기화"
          },
          {
            "title": "LRU 페이지 부재(Page Fault) 계산 연습 5문항 풀이",
            "minutes": 30,
            "reason": "실전 계산 문제 대비",
            "chapterName": "가상 메모리"
          }
        ]
      }
      ''';

      final result = AiStudyRecommendation.fromRawAnswer(
        targetExamId: 'exam_os_1',
        rawAnswer: rawJson,
      );

      expect(result.targetExamId, 'exam_os_1');
      expect(result.generalStrategy, contains('목표 학점이 A+'));
      expect(result.chapterTips.length, 2);
      expect(result.chapterTips[0].chapterName, '프로세스 동기화');
      expect(result.recommendedTasks.length, 2);
      expect(result.recommendedTasks[0].title, contains('세마포어'));
      expect(result.recommendedTasks[0].minutes, 45);
      expect(result.recommendedTasks[0].isSelected, isTrue);
      expect(result.selectedTotalMinutes, 75);
      expect(result.selectedCount, 2);
    });

    test('3. 마크다운 코드블록(```json) 포함된 응답도 안전하게 파싱', () {
      final rawWithMarkdown = '''
      다음은 학생을 위한 맞춤형 학습 계획입니다:
      ```json
      {
        "generalStrategy": "철저한 복습이 필요합니다.",
        "chapterTips": [],
        "recommendedTasks": [
          {
            "title": "가상 메모리 페이징 테이블 구조 정리",
            "minutes": 60,
            "reason": "개념 다지기",
            "chapterName": "가상 메모리"
          }
        ]
      }
      ```
      화이팅입니다!
      ''';

      final result = AiStudyRecommendation.fromRawAnswer(
        targetExamId: 'exam_os_1',
        rawAnswer: rawWithMarkdown,
      );

      expect(result.generalStrategy, '철저한 복습이 필요합니다.');
      expect(result.recommendedTasks.length, 1);
      expect(result.recommendedTasks.first.minutes, 60);
    });

    test('4. 임의의 분 단위를 가장 가까운 유효 시간(15, 30, 45, 60, 90, 120)으로 자동 정규화', () {
      expect(AiRecommendedTask.normalizeMinutes(25), 30);
      expect(AiRecommendedTask.normalizeMinutes(10), 15);
      expect(AiRecommendedTask.normalizeMinutes(50), 45);
      expect(AiRecommendedTask.normalizeMinutes(70), 60);
      expect(AiRecommendedTask.normalizeMinutes(100), 90);
      expect(AiRecommendedTask.normalizeMinutes(150), 120);
      expect(AiRecommendedTask.normalizeMinutes('45'), 45);
      expect(AiRecommendedTask.normalizeMinutes(null), 30);
    });

    test('5. 기존 공부 목록과의 중복 항목 자동 필터링 검증', () {
      final rawJson = '''
      {
        "generalStrategy": "전략",
        "chapterTips": [],
        "recommendedTasks": [
          { "title": "이미 등록된 공부 항목", "minutes": 30, "reason": "이유 1", "chapterName": "단원 1" },
          { "title": "신규 추천 공부 항목", "minutes": 45, "reason": "이유 2", "chapterName": "단원 2" },
          { "title": "신규 추천 공부 항목", "minutes": 45, "reason": "중복 항목", "chapterName": "단원 2" }
        ]
      }
      ''';

      final result = AiStudyRecommendation.fromRawAnswer(
        targetExamId: 'exam_os_1',
        rawAnswer: rawJson,
        existingTaskTitles: ['이미 등록된 공부 항목'],
      );

      expect(result.recommendedTasks.length, 1);
      expect(result.recommendedTasks.first.title, '신규 추천 공부 항목');
    });

    test('6. 비정상 응답 시 FormatException 발생 및 상세 원인 검증', () {
      // 빈 문자열
      expect(
        () => AiStudyRecommendation.fromRawAnswer(
          targetExamId: 'exam_1',
          rawAnswer: '   ',
        ),
        throwsA(isA<FormatException>()),
      );

      // JSON 파싱 불가
      expect(
        () => AiStudyRecommendation.fromRawAnswer(
          targetExamId: 'exam_1',
          rawAnswer: '죄송합니다, 답변을 생성할 수 없습니다.',
        ),
        throwsA(isA<FormatException>()),
      );

      // 필수 필드 누락
      expect(
        () => AiStudyRecommendation.fromRawAnswer(
          targetExamId: 'exam_1',
          rawAnswer: jsonEncode({'chapterTips': []}),
        ),
        throwsA(isA<FormatException>()),
      );

      // 추천 항목이 비어 있는 경우
      expect(
        () => AiStudyRecommendation.fromRawAnswer(
          targetExamId: 'exam_1',
          rawAnswer: jsonEncode({
            'generalStrategy': '좋은 전략',
            'chapterTips': [],
            'recommendedTasks': [],
          }),
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('7. 문자열 내부의 이스케이프되지 않은 개행(\n) 및 제어 문자가 포함되어 있어도 안전하게 정제하여 파싱', () {
      // JSON 표준상 문자열 값 내부의 원시 0x0A(개행), 0x09(탭)은 SyntaxError: Bad control character를 유발함
      // 이스케이프되지 않은 원시 개행 문자(0x0A)와 탭 문자(0x09)를 포함한 raw 문자열 생성
      final rawWithControlChars = '{\n'
          '  "generalStrategy": "1줄 전략입니다.\n2줄 전략입니다.",\n'
          '  "chapterTips": [\n'
          '    { "chapterName": "프로세스 동기화", "tip": "핵심 팁 1\t핵심 팁 2" }\n'
          '  ],\n'
          '  "recommendedTasks": [\n'
          '    {\n'
          '      "title": "동기화 알고리즘 분석",\n'
          '      "minutes": 30,\n'
          '      "reason": "단원 이해도 부족\n보강 필요",\n'
          '      "chapterName": "프로세스 동기화"\n'
          '    }\n'
          '  ]\n'
          '}';

      final result = AiStudyRecommendation.fromRawAnswer(
        targetExamId: 'exam_os_1',
        rawAnswer: rawWithControlChars,
      );

      expect(result.generalStrategy, contains('1줄 전략입니다.\n2줄 전략입니다.'));
      expect(result.chapterTips.first.tip, contains('핵심 팁 1\t핵심 팁 2'));
      expect(result.recommendedTasks.first.reason, contains('단원 이해도 부족\n보강 필요'));
      expect(result.recommendedTasks.first.title, '동기화 알고리즘 분석');
    });

    test('8. sanitizeJson 메서드: 제어 문자 이스케이프 및 정상 문자열/기존 이스케이프 보존 검증', () {
      final input = '{"desc": "줄바꿈\n탭\t캐리지리턴\r이미이스케이프된\\n따옴표\\"끝"}';
      final sanitized = AiStudyRecommendation.sanitizeJson(input);

      // JSON 표준 파싱이 정상 동작해야 함
      final decoded = jsonDecode(sanitized) as Map<String, dynamic>;
      expect(decoded['desc'], contains('줄바꿈\n탭\t캐리지리턴\r이미이스케이프된\n따옴표"끝'));
    });
  });
}
