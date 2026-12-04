import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:step_up/exam_form_page.dart';
import 'package:step_up/gemini_proxy_service.dart';

void main() {
  group('GeminiProxyService 단위 테스트', () {
    test('1. 빈 프롬프트 전송 시 emptyPrompt 예외 발생 및 네트워크 미호출', () async {
      var called = false;
      final mockClient = MockClient((req) async {
        called = true;
        return http.Response('{}', 200);
      });

      final service = GeminiProxyService(
        client: mockClient,
        tokenProvider: MemoryTokenProvider('valid_test_token'),
      );

      expect(
        () => service.ask(prompt: '   '),
        throwsA(
          isA<GeminiProxyException>().having(
            (e) => e.type,
            'type',
            GeminiProxyErrorType.emptyPrompt,
          ),
        ),
      );
      expect(called, isFalse);
    });

    test('2. 토큰 미설정 시 missingToken 예외 발생 및 네트워크 미호출', () async {
      var called = false;
      final mockClient = MockClient((req) async {
        called = true;
        return http.Response('{}', 200);
      });

      final service = GeminiProxyService(
        client: mockClient,
        tokenProvider: MemoryTokenProvider(null),
      );

      expect(
        () => service.ask(prompt: '운영체제 시험 공부 방법 추천해 줘'),
        throwsA(
          isA<GeminiProxyException>().having(
            (e) => e.type,
            'type',
            GeminiProxyErrorType.missingToken,
          ),
        ),
      );
      expect(called, isFalse);
    });

    test('3. 정상 응답 성공 및 Authorization 헤더 전달 검증', () async {
      final tokenProvider = MemoryTokenProvider('secret_sample_token');
      final mockClient = MockClient((req) async {
        expect(req.headers['Authorization'], 'Bearer secret_sample_token');
        expect(req.headers['Content-Type'], 'application/json');
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['prompt'], '질문 테스트');

        return http.Response(
          jsonEncode({
            'service': 'StepUp Gemini Proxy',
            'status': 'success',
            'model': 'gemini-3.6-flash',
            'answer': '추천 공부 계획입니다.',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = GeminiProxyService(
        client: mockClient,
        tokenProvider: tokenProvider,
      );

      final res = await service.ask(prompt: '질문 테스트');
      expect(res.status, 'success');
      expect(res.model, 'gemini-3.6-flash');
      expect(res.answer, '추천 공부 계획입니다.');
      expect(service.cacheCount, 1);
    });

    test('4. 캐싱 동작 검증: 동일한 질문은 중복 API 호출 없이 캐시 반환', () async {
      var callCount = 0;
      final mockClient = MockClient((req) async {
        callCount++;
        return http.Response(
          jsonEncode({
            'service': 'StepUp Gemini Proxy',
            'status': 'success',
            'model': 'gemini-3.6-flash',
            'answer': '답변 #$callCount',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = GeminiProxyService(
        client: mockClient,
        tokenProvider: MemoryTokenProvider('token_1'),
      );

      // 첫 호출
      final res1 = await service.ask(prompt: '동일 질문');
      expect(res1.answer, '답변 #1');
      expect(callCount, 1);

      // 두 번째 호출: 캐시에서 가져와야 하므로 callCount 증가하지 않음
      final res2 = await service.ask(prompt: '동일 질문');
      expect(res2.answer, '답변 #1');
      expect(callCount, 1);

      // forceRefresh = true 인 경우 재호출 확인
      final res3 = await service.ask(prompt: '동일 질문', forceRefresh: true);
      expect(res3.answer, '답변 #2');
      expect(callCount, 2);
    });

    test('5. 동일 프롬프트 동시 요청 시 1회만 호출되고 Future 공유', () async {
      var callCount = 0;
      final mockClient = MockClient((req) async {
        callCount++;
        await Future.delayed(const Duration(milliseconds: 50));
        return http.Response(
          jsonEncode({
            'service': 'StepUp Gemini Proxy',
            'status': 'success',
            'model': 'gemini-3.6-flash',
            'answer': '동시 요청 응답',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = GeminiProxyService(
        client: mockClient,
        tokenProvider: MemoryTokenProvider('token_concurrent'),
      );

      final f1 = service.ask(prompt: '동시 요청');
      final f2 = service.ask(prompt: '동시 요청');

      final results = await Future.wait([f1, f2]);
      expect(results[0].answer, '동시 요청 응답');
      expect(results[1].answer, '동시 요청 응답');
      expect(callCount, 1);
    });

    test('6. HTTP 오류 코드 매핑 테스트 (400, 401, 429, 503, 524)', () async {
      final mock400 = MockClient(
        (req) async => http.Response('{"error":"Invalid request"}', 400),
      );
      final service400 = GeminiProxyService(
        client: mock400,
        tokenProvider: MemoryTokenProvider('token'),
      );
      expect(
        () => service400.ask(prompt: 'test'),
        throwsA(
          isA<GeminiProxyException>().having(
            (e) => e.type,
            'type',
            GeminiProxyErrorType.badRequest,
          ),
        ),
      );

      final mock401 = MockClient(
        (req) async => http.Response('Unauthorized', 401),
      );
      final service401 = GeminiProxyService(
        client: mock401,
        tokenProvider: MemoryTokenProvider('wrong_token'),
      );
      expect(
        () => service401.ask(prompt: 'test'),
        throwsA(
          isA<GeminiProxyException>().having(
            (e) => e.type,
            'type',
            GeminiProxyErrorType.unauthorized,
          ),
        ),
      );

      final mock429 = MockClient(
        (req) async => http.Response('Rate limit', 429),
      );
      final service429 = GeminiProxyService(
        client: mock429,
        tokenProvider: MemoryTokenProvider('token'),
      );
      expect(
        () => service429.ask(prompt: 'test'),
        throwsA(
          isA<GeminiProxyException>().having(
            (e) => e.type,
            'type',
            GeminiProxyErrorType.rateLimited,
          ),
        ),
      );

      final mock503 = MockClient(
        (req) async => http.Response('Overloaded', 503),
      );
      final service503 = GeminiProxyService(
        client: mock503,
        tokenProvider: MemoryTokenProvider('token'),
      );
      expect(
        () => service503.ask(prompt: 'test'),
        throwsA(
          isA<GeminiProxyException>().having(
            (e) => e.type,
            'type',
            GeminiProxyErrorType.serverUnavailable,
          ),
        ),
      );

      final mock524 = MockClient(
        (req) async => http.Response('A timeout occurred', 524),
      );
      final service524 = GeminiProxyService(
        client: mock524,
        tokenProvider: MemoryTokenProvider('token'),
      );
      expect(
        () => service524.ask(prompt: 'test'),
        throwsA(
          isA<GeminiProxyException>().having(
            (e) => e.type,
            'type',
            GeminiProxyErrorType.serverUnavailable,
          ),
        ),
      );
    });

    test('7. 빈 답변 및 비정상 응답 처리 검증', () async {
      final mockEmptyAnswer = MockClient(
        (req) async => http.Response(
          jsonEncode({
            'service': 'StepUp Gemini Proxy',
            'status': 'success',
            'model': 'gemini-3.6-flash',
            'answer': '   ',
          }),
          200,
        ),
      );
      final serviceEmpty = GeminiProxyService(
        client: mockEmptyAnswer,
        tokenProvider: MemoryTokenProvider('token'),
      );
      expect(
        () => serviceEmpty.ask(prompt: 'test'),
        throwsA(
          isA<GeminiProxyException>().having(
            (e) => e.type,
            'type',
            GeminiProxyErrorType.invalidResponse,
          ),
        ),
      );
    });

    test('8. buildExamStudyPrompt 헬퍼 프롬프트 생성 테스트', () {
      final exam = ExamInfo(
        id: 'exam_ai_1',
        subject: '자료구조',
        grade: 'A+',
        examDate: DateTime.now().add(const Duration(days: 7)),
        dailyStudyMinutes: 120,
        chapters: [
          ChapterInfo(name: '트리 탐색', level: '어려움'),
          ChapterInfo(name: '스택/큐', level: '잘 알고 있음'),
        ],
      );

      final prompt = GeminiProxyService.buildExamStudyPrompt(
        exam: exam,
        daysLeft: 7,
      );
      expect(prompt, contains('자료구조'));
      expect(prompt, contains('목표 학점: A+'));
      expect(prompt, contains('D-7'));
      expect(prompt, contains('트리 탐색 (이해도: 어려움)'));
      expect(prompt, contains('스택/큐 (이해도: 잘 알고 있음)'));
      expect(prompt, contains('15분, 30분, 45분, 60분, 90분, 120분'));
    });

    test('9. removeCache 특정 프롬프트 캐시 삭제 검증', () async {
      int calls = 0;
      final mock = MockClient((req) async {
        calls++;
        final jsonStr = jsonEncode({
          'service': 'gemini-proxy',
          'status': 'success',
          'model': 'gemini-3.5-flash-lite',
          'answer': '답변 $calls',
        });
        return http.Response.bytes(
          utf8.encode(jsonStr),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = GeminiProxyService(
        client: mock,
        tokenProvider: MemoryTokenProvider('tok'),
      );

      final res1 = await service.ask(prompt: '질문');
      expect(res1.answer, '답변 1');
      expect(service.cacheCount, 1);

      // 캐시 삭제
      service.removeCache('질문');
      expect(service.cacheCount, 0);

      // 재요청 시 네트워크 재호출
      final res2 = await service.ask(prompt: '질문');
      expect(res2.answer, '답변 2');
      expect(calls, 2);
    });
  });
}
