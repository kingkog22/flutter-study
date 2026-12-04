import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'exam_form_page.dart';

/// Gemini Proxy API 오류 유형
enum GeminiProxyErrorType {
  missingToken,
  emptyPrompt,
  badRequest, // 400
  unauthorized, // 401
  rateLimited, // 429
  serverUnavailable, // 500, 503, 524 등 5xx
  timeout,
  network,
  invalidResponse,
  unknown,
}

/// Gemini Proxy 통신 예외 클래스
class GeminiProxyException implements Exception {
  final GeminiProxyErrorType type;
  final String message;
  final int? statusCode;

  const GeminiProxyException({
    required this.type,
    required this.message,
    this.statusCode,
  });

  @override
  String toString() => 'GeminiProxyException($type, statusCode: $statusCode): $message';
}

/// Cloudflare Worker 중계 서버 응답 데이터 모델
class GeminiProxyResponse {
  final String service;
  final String status;
  final String model;
  final String answer;

  const GeminiProxyResponse({
    required this.service,
    required this.status,
    required this.model,
    required this.answer,
  });

  factory GeminiProxyResponse.fromJson(Map<String, dynamic> json) {
    final service = json['service'] as String? ?? '';
    final status = json['status'] as String? ?? '';
    final model = json['model'] as String? ?? '';
    final answer = json['answer'] as String? ?? '';

    if (status != 'success') {
      throw GeminiProxyException(
        type: GeminiProxyErrorType.invalidResponse,
        message: '서버 상태 응답이 성공(success)이 아닙니다. ($status)',
      );
    }

    if (answer.trim().isEmpty) {
      throw const GeminiProxyException(
        type: GeminiProxyErrorType.invalidResponse,
        message: 'AI가 빈 답변을 반환했습니다.',
      );
    }

    return GeminiProxyResponse(
      service: service,
      status: status,
      model: model,
      answer: answer,
    );
  }

  Map<String, dynamic> toJson() => {
        'service': service,
        'status': status,
        'model': model,
        'answer': answer,
      };
}

/// 인증 인터페이스: 향후 외부 공개 시 서버 세션/JWT 인증으로 교체 가능
abstract class TokenProvider {
  String? getToken();
}

/// 개발/개인 시연용 메모리 임시 토큰 프로바이더
/// (로컬 저장소나 SharedPreferences에 영구 저장하지 않음)
class MemoryTokenProvider implements TokenProvider {
  String? _token;

  MemoryTokenProvider([String? initialToken]) : _token = initialToken;

  void setToken(String? token) {
    _token = token?.trim().isEmpty == true ? null : token?.trim();
  }

  void clear() {
    _token = null;
  }

  @override
  String? getToken() => _token;
}

/// Gemini API 중계 서버 통신 서비스
class GeminiProxyService {
  static const String defaultEndpoint = String.fromEnvironment(
    'STEPUP_PROXY_ENDPOINT',
    defaultValue: 'https://your-worker-name.your-subdomain.workers.dev/',
  );
  static const Duration defaultTimeout = Duration(seconds: 90);
  static const int maxCacheSize = 20;

  final http.Client _client;
  final String endpoint;
  final Duration timeout;
  final TokenProvider _tokenProvider;

  // 최대 캐시 크기를 제한하는 LRU/FIFO 구조의 캐시 맵 (LinkedHashMap)
  final LinkedHashMap<String, GeminiProxyResponse> _cache =
      LinkedHashMap<String, GeminiProxyResponse>();

  // 동일 요청 및 동시 요청 잠금
  String? _currentInFlightPrompt;
  Future<GeminiProxyResponse>? _inFlightRequest;

  GeminiProxyService({
    http.Client? client,
    String? endpoint,
    Duration? timeout,
    TokenProvider? tokenProvider,
  })  : _client = client ?? http.Client(),
        endpoint = endpoint ?? defaultEndpoint,
        timeout = timeout ?? defaultTimeout,
        _tokenProvider = tokenProvider ?? MemoryTokenProvider();

  TokenProvider get tokenProvider => _tokenProvider;

  bool get isLoading => _inFlightRequest != null;

  int get cacheCount => _cache.length;

  void clearCache() {
    _cache.clear();
  }

  /// 특정 프롬프트의 캐시를 삭제 (파싱 실패 또는 오류 발생 시 잘못된 응답 반복 반환 방지)
  void removeCache(String prompt) {
    _cache.remove(prompt.trim());
  }

  /// AI 프롬프트 질의 요청
  /// [forceRefresh]가 true이면 캐시를 무시하고 새로 요청함
  Future<GeminiProxyResponse> ask({
    required String prompt,
    bool forceRefresh = false,
  }) async {
    final trimmedPrompt = prompt.trim();

    // 1. 사전 유효성 검사 (클라이언트 검증으로 불필요한 호출 방지)
    if (trimmedPrompt.isEmpty) {
      throw const GeminiProxyException(
        type: GeminiProxyErrorType.emptyPrompt,
        message: '질문(프롬프트)을 입력해 주세요.',
      );
    }

    final token = _tokenProvider.getToken();
    if (token == null || token.isEmpty) {
      throw const GeminiProxyException(
        type: GeminiProxyErrorType.missingToken,
        message: '인증 토큰이 설정되지 않았습니다. 개발용 TEST_TOKEN을 먼저 입력해 주세요.',
      );
    }

    // 2. 캐시 확인 (사용량 절약)
    if (!forceRefresh && _cache.containsKey(trimmedPrompt)) {
      // LinkedHashMap 순서를 갱신하여 LRU 유지
      final cached = _cache.remove(trimmedPrompt)!;
      _cache[trimmedPrompt] = cached;
      return cached;
    }

    // 3. 동일 요청 및 중복 진행 중 요청 처리
    if (_inFlightRequest != null) {
      if (_currentInFlightPrompt == trimmedPrompt) {
        // 동일 프롬프트 요청이면 기존 Future 공유
        return await _inFlightRequest!;
      } else {
        // 이미 다른 요청이 진행 중이면 중복 요청 방지
        throw const GeminiProxyException(
          type: GeminiProxyErrorType.network,
          message: '이전 AI 요청이 아직 진행 중입니다. 잠시만 기다려 주세요.',
        );
      }
    }

    // 4. 네트워크 요청 실행
    final future = _executeRequest(trimmedPrompt, token);
    _currentInFlightPrompt = trimmedPrompt;
    _inFlightRequest = future;

    try {
      final response = await future;

      // 성공 시 캐시 저장 및 크기 제한 관리
      _cache[trimmedPrompt] = response;
      if (_cache.length > maxCacheSize) {
        _cache.remove(_cache.keys.first); // 가장 오래된 캐시 삭제
      }

      return response;
    } finally {
      _currentInFlightPrompt = null;
      _inFlightRequest = null;
    }
  }

  Future<GeminiProxyResponse> _executeRequest(
    String prompt,
    String token,
  ) async {
    final uri = Uri.parse(endpoint);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
    final body = jsonEncode({'prompt': prompt});

    http.Response res;
    try {
      res = await _client.post(uri, headers: headers, body: body).timeout(timeout);
    } on TimeoutException {
      throw const GeminiProxyException(
        type: GeminiProxyErrorType.timeout,
        message: 'AI 응답 시간이 초과되었습니다(90초). 잠시 후 다시 시도해 주세요.',
      );
    } catch (e) {
      if (e is GeminiProxyException) rethrow;
      throw GeminiProxyException(
        type: GeminiProxyErrorType.network,
        message: '네트워크 연결 또는 CORS 통신에 실패했습니다: $e',
      );
    }

    // 상태 코드별 상세 예외 처리
    if (res.statusCode == 200) {
      try {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is! Map<String, dynamic>) {
          throw const GeminiProxyException(
            type: GeminiProxyErrorType.invalidResponse,
            message: '서버 응답 형식이 올바르지 않습니다(JSON 객체가 아님).',
            statusCode: 200,
          );
        }
        return GeminiProxyResponse.fromJson(decoded);
      } catch (e) {
        if (e is GeminiProxyException) rethrow;
        throw GeminiProxyException(
          type: GeminiProxyErrorType.invalidResponse,
          message: '응답 데이터를 파싱하지 못했습니다: $e',
          statusCode: 200,
        );
      }
    } else if (res.statusCode == 400) {
      String detail = '';
      try {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is Map && decoded['error'] != null) {
          detail = ': ${decoded['error']}';
        }
      } catch (_) {}
      throw GeminiProxyException(
        type: GeminiProxyErrorType.badRequest,
        message: '요청 형식이 잘못되었습니다(400)$detail. 질문 내용을 확인해 주세요.',
        statusCode: 400,
      );
    } else if (res.statusCode == 401) {
      throw const GeminiProxyException(
        type: GeminiProxyErrorType.unauthorized,
        message: '인증에 실패했습니다(401). TEST_TOKEN을 다시 확인해 주세요.',
        statusCode: 401,
      );
    } else if (res.statusCode == 429) {
      throw const GeminiProxyException(
        type: GeminiProxyErrorType.rateLimited,
        message: '요청 한도(Rate Limit)를 초과했습니다(429). 잠시 후 다시 시도해 주세요.',
        statusCode: 429,
      );
    } else if (res.statusCode == 524) {
      throw const GeminiProxyException(
        type: GeminiProxyErrorType.serverUnavailable,
        message: 'Cloudflare Workers 응답 시간 초과(524 Timeout)가 발생했습니다. 잠시 후 다시 시도해 주세요.',
        statusCode: 524,
      );
    } else if (res.statusCode >= 500) {
      throw GeminiProxyException(
        type: GeminiProxyErrorType.serverUnavailable,
        message: 'AI 서버가 일시적으로 원활하지 않습니다(${res.statusCode}). 잠시 후 다시 시도해 주세요.',
        statusCode: res.statusCode,
      );
    } else {
      throw GeminiProxyException(
        type: GeminiProxyErrorType.unknown,
        message: '서버 오류가 발생했습니다(HTTP ${res.statusCode}).',
        statusCode: res.statusCode,
      );
    }
  }

  /// 시험 정보를 기반으로 맞춤형 공부 계획 추천 프롬프트를 구성하는 헬퍼 메서드
  static String buildExamStudyPrompt({
    required ExamInfo exam,
    int? daysLeft,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('당신은 대학생 시험 대비 전문 AI 학습 코치 "StepUp"입니다.');
    buffer.writeln('다음 학생의 시험 일정과 학습 상태를 분석하여 최적의 공부 방법과 오늘 실천할 구체적인 공부 항목 목록을 추천해 주세요.');
    buffer.writeln();
    buffer.writeln('[시험 정보]');
    buffer.writeln('- 과목명: ${exam.subject}');
    buffer.writeln('- 목표 학점: ${exam.grade}');
    if (daysLeft != null) {
      buffer.writeln('- 남은 일수: D-$daysLeft');
    } else {
      final now = DateTime.now();
      final diff = exam.examDate.difference(DateTime(now.year, now.month, now.day)).inDays;
      buffer.writeln('- 남은 일수: D-${diff >= 0 ? diff : 0}');
    }
    buffer.writeln('- 하루 공부 가능 시간: ${exam.dailyStudyMinutes}분');
    buffer.writeln();
    buffer.writeln('[시험 범위 및 단원별 이해도]');
    if (exam.chapters.isEmpty) {
      buffer.writeln('- 등록된 시험 범위가 없습니다.');
    } else {
      for (var i = 0; i < exam.chapters.length; i++) {
        final c = exam.chapters[i];
        buffer.writeln('  ${i + 1}. ${c.name} (이해도: ${c.level})');
      }
    }
    buffer.writeln();
    buffer.writeln('[응답 지침]');
    buffer.writeln('1. 학생의 목표 학점과 단원별 이해도(어려움 우선 배분)를 고려해 핵심 공부 전략을 3~4줄로 명확히 조언해 주세요.');
    buffer.writeln('2. 오늘 바로 실천할 수 있는 3~5개의 구체적인 공부 항목을 제안해 주세요.');
    buffer.writeln('3. 각 항목의 권장 소요 시간은 15분, 30분, 45분, 60분, 90분, 120분 중 하나로 지정해 주세요.');
    buffer.writeln('4. 읽기 편하게 한국어로 친절하고 격려하는 어조로 작성해 주세요.');

    return buffer.toString();
  }
}
