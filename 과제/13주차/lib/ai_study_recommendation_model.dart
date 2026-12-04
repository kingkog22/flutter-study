import 'dart:convert';
import 'exam_form_page.dart';

/// 단원별 맞춤형 공부 방법 팁 모델
class ChapterStudyTip {
  final String chapterName;
  final String tip;

  const ChapterStudyTip({
    required this.chapterName,
    required this.tip,
  });

  factory ChapterStudyTip.fromJson(Map<String, dynamic> json) {
    return ChapterStudyTip(
      chapterName: (json['chapterName'] as String? ?? '').trim(),
      tip: (json['tip'] as String? ?? '').trim(),
    );
  }

  Map<String, dynamic> toJson() => {
        'chapterName': chapterName,
        'tip': tip,
      };
}

/// AI가 추천한 구체적인 실천 가능 공부 항목 모델
class AiRecommendedTask {
  final String title;
  final int minutes;
  final String reason;
  final String chapterName;
  bool isSelected;

  AiRecommendedTask({
    required this.title,
    required this.minutes,
    required this.reason,
    required this.chapterName,
    this.isSelected = true,
  });

  static const List<int> allowedMinutes = [15, 30, 45, 60, 90, 120];

  /// 임의의 분 단위를 가장 가까운 유효 시간(15, 30, 45, 60, 90, 120)으로 매핑
  static int normalizeMinutes(dynamic raw) {
    final numVal = raw is num ? raw.toInt() : int.tryParse(raw.toString()) ?? 30;
    if (allowedMinutes.contains(numVal)) return numVal;

    int closest = allowedMinutes.first;
    int minDiff = (numVal - closest).abs();
    for (final m in allowedMinutes) {
      final diff = (numVal - m).abs();
      if (diff < minDiff) {
        minDiff = diff;
        closest = m;
      }
    }
    return closest;
  }

  factory AiRecommendedTask.fromJson(Map<String, dynamic> json) {
    final title = (json['title'] as String? ?? '').trim();
    if (title.isEmpty) {
      throw const FormatException('추천 항목 제목이 비어 있습니다.');
    }

    final reason = (json['reason'] as String? ?? '').trim();
    final chapterName = (json['chapterName'] as String? ?? '').trim();
    final minutes = normalizeMinutes(json['minutes']);

    return AiRecommendedTask(
      title: title,
      minutes: minutes,
      reason: reason.isEmpty ? '단원 이해도 기반 추천' : reason,
      chapterName: chapterName,
      isSelected: true,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'minutes': minutes,
        'reason': reason,
        'chapterName': chapterName,
      };
}

/// AI 맞춤형 공부 추천 전체 응답 모델
class AiStudyRecommendation {
  final String targetExamId;
  final String generalStrategy;
  final List<ChapterStudyTip> chapterTips;
  final List<AiRecommendedTask> recommendedTasks;

  const AiStudyRecommendation({
    required this.targetExamId,
    required this.generalStrategy,
    required this.chapterTips,
    required this.recommendedTasks,
  });

  /// 선택된 항목들의 총 예상 소요 시간(분) 합산
  int get selectedTotalMinutes => recommendedTasks
      .where((t) => t.isSelected)
      .fold<int>(0, (sum, t) => sum + t.minutes);

  /// 선택된 항목 개수
  int get selectedCount => recommendedTasks.where((t) => t.isSelected).length;

  /// JSON 문자열 내부의 이스케이프되지 않은 제어 문자(줄바꿈 0x0A, 탭 0x09, 캐리지리턴 0x0D 등)를
  /// 안전하게 이스케이프(\n, \t, \r)하여 RFC 8259 호환 JSON으로 복구
  static String sanitizeJson(String input) {
    final buffer = StringBuffer();
    bool inString = false;
    bool isEscaped = false;

    for (int i = 0; i < input.length; i++) {
      final charCode = input.codeUnitAt(i);

      if (!inString) {
        if (charCode == 0x22) {
          // '"'
          inString = true;
          isEscaped = false;
          buffer.writeCharCode(charCode);
        } else {
          buffer.writeCharCode(charCode);
        }
      } else {
        if (isEscaped) {
          buffer.writeCharCode(charCode);
          isEscaped = false;
        } else if (charCode == 0x5C) {
          // '\'
          isEscaped = true;
          buffer.writeCharCode(charCode);
        } else if (charCode == 0x22) {
          // '"'
          inString = false;
          buffer.writeCharCode(charCode);
        } else if (charCode < 0x20) {
          // 제어 문자 (0x00 ~ 0x1F) 안전 이스케이프
          switch (charCode) {
            case 0x0A: // '\n'
              buffer.write(r'\n');
              break;
            case 0x0D: // '\r'
              buffer.write(r'\r');
              break;
            case 0x09: // '\t'
              buffer.write(r'\t');
              break;
            case 0x08: // '\b'
              buffer.write(r'\b');
              break;
            case 0x0C: // '\f'
              buffer.write(r'\f');
              break;
            default:
              buffer.write(
                r'\u00' + charCode.toRadixString(16).padLeft(2, '0'),
              );
              break;
          }
        } else {
          buffer.writeCharCode(charCode);
        }
      }
    }
    return buffer.toString();
  }

  /// Gemini 응답 문자열에서 순수 JSON을 정제·추출하여 유효성 검증 후 객체화
  factory AiStudyRecommendation.fromRawAnswer({
    required String targetExamId,
    required String rawAnswer,
    List<String> existingTaskTitles = const [],
  }) {
    final trimmed = rawAnswer.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('AI 응답 내용이 비어 있습니다.');
    }

    // 마크다운 코드블록(```json ... ```) 또는 앞뒤 부가 텍스트 제거하고 가장 외곽의 { ... } 추출
    String jsonString = trimmed;
    final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(trimmed);
    if (jsonMatch != null) {
      jsonString = jsonMatch.group(0)!;
    }

    dynamic decoded;
    try {
      // 1차 시도: 표준 jsonDecode 시도 (정상적인 JSON 데이터는 원본 그대로 가장 빠르게 파싱)
      decoded = jsonDecode(jsonString);
    } catch (_) {
      try {
        // 2차 시도: 문자열 내부 제어 문자(이스케이프되지 않은 줄바꿈/탭 등) 안전 정제 후 재시도
        final sanitized = sanitizeJson(jsonString);
        decoded = jsonDecode(sanitized);
      } catch (e) {
        throw FormatException('AI 응답을 JSON으로 파싱할 수 없습니다: $e');
      }
    }

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('AI 응답의 최상위 형식이 JSON 객체가 아닙니다.');
    }

    final generalStrategy = (decoded['generalStrategy'] as String? ?? '').trim();
    if (generalStrategy.isEmpty) {
      throw const FormatException('종합 학습 전략(generalStrategy)이 누락되었습니다.');
    }

    // 단원별 팁 파싱
    final rawTips = decoded['chapterTips'];
    final chapterTips = <ChapterStudyTip>[];
    if (rawTips is List) {
      for (final item in rawTips) {
        if (item is Map) {
          final tip = ChapterStudyTip.fromJson(Map<String, dynamic>.from(item));
          if (tip.tip.isNotEmpty) {
            chapterTips.add(tip);
          }
        }
      }
    }

    // 추천 공부 항목 파싱 및 중복 검증
    final rawTasks = decoded['recommendedTasks'];
    if (rawTasks is! List || rawTasks.isEmpty) {
      throw const FormatException('추천 공부 항목(recommendedTasks)이 없거나 올바르지 않습니다.');
    }

    final recommendedTasks = <AiRecommendedTask>[];
    final seenTitles = <String>{...existingTaskTitles.map((t) => t.trim().toLowerCase())};

    for (final item in rawTasks) {
      if (item is Map) {
        try {
          final task = AiRecommendedTask.fromJson(Map<String, dynamic>.from(item));
          final lowerTitle = task.title.toLowerCase();

          // 동일 시험의 기존 공부 목록 및 이번 추천 내 중복 배제
          if (!seenTitles.contains(lowerTitle)) {
            seenTitles.add(lowerTitle);
            recommendedTasks.add(task);
          }
        } catch (_) {
          // 비정상적인 개별 항목은 스킵
        }
      }
    }

    if (recommendedTasks.isEmpty) {
      throw const FormatException('유효한 추천 공부 항목이 생성되지 않았거나 모두 기존 목록과 중복됩니다.');
    }

    return AiStudyRecommendation(
      targetExamId: targetExamId,
      generalStrategy: generalStrategy,
      chapterTips: chapterTips,
      recommendedTasks: recommendedTasks,
    );
  }

  /// 사용자가 등록한 시험 정보를 종합 분석하여 순수 JSON 출력을 유도하는 프롬프트 생성기
  static String buildStructuredExamPrompt({
    required ExamInfo exam,
    required int daysLeft,
    List<String> existingTaskTitles = const [],
  }) {
    final buffer = StringBuffer();
    buffer.writeln('당신은 대학생 시험 대비 전문 AI 학습 코치 "StepUp"입니다.');
    buffer.writeln('사용자가 입력한 시험 정보와 단원별 이해도를 정밀 분석하여 맞춤형 공부 전략과 오늘 실천할 수 있는 구체적인 공부 항목을 추천해 주세요.');
    buffer.writeln();
    buffer.writeln('[학생의 시험 정보]');
    buffer.writeln('- 과목명: ${exam.subject}');
    buffer.writeln('- 목표 학점: ${exam.grade}');
    buffer.writeln('- 시험 날짜: ${exam.examDate.year}년 ${exam.examDate.month}월 ${exam.examDate.day}일');
    buffer.writeln('- 남은 일수: ${daysLeft <= 0 ? (daysLeft == 0 ? "D-DAY (오늘)" : "D+${-daysLeft} (시험일 경과)") : "D-$daysLeft"}');
    buffer.writeln('- 하루 공부 가능 시간: ${exam.dailyStudyMinutes}분');
    buffer.writeln();

    buffer.writeln('[시험 범위 및 단원별 이해도]');
    if (exam.chapters.isEmpty) {
      buffer.writeln('- 등록된 시험 범위가 없습니다. 전반적인 핵심 개념 중심 전략을 세워주세요.');
    } else {
      for (var i = 0; i < exam.chapters.length; i++) {
        final c = exam.chapters[i];
        buffer.writeln('  ${i + 1}. 단원명: "${c.name}", 현재 이해도: [${c.level}]');
      }
    }
    buffer.writeln();

    if (existingTaskTitles.isNotEmpty) {
      buffer.writeln('[이미 등록되어 있는 공부 항목 (중복 추천 금지)]');
      for (final t in existingTaskTitles.take(10)) {
        buffer.writeln('- $t');
      }
      buffer.writeln();
    }

    buffer.writeln('[추천 작성 원칙 - 필수 준수]');
    buffer.writeln('1. 학생의 목표 학점(${exam.grade}), 남은 기간($daysLeft일), 단원별 이해도(어려움 > 보통 > 잘 알고 있음)를 종합적으로 분석하세요.');
    buffer.writeln('   - 이해도가 "어려움"인 단원은 기초 개념과 예제 중심으로 제안하세요.');
    buffer.writeln('   - 이해도가 "보통"인 단원은 핵심 개념 복습과 유형별 문제 중심으로 제안하세요.');
    buffer.writeln('   - 이해도가 "잘 알고 있음"인 단원은 응용 및 실전 연습 중심으로 제안하세요.');
    buffer.writeln('2. 추상적인 문구(예: "개념 공부하기", "복습하기")는 절대 금지합니다. 단원명과 구체적인 학습 행동이 포함된 실행 가능한 제목을 작성하세요. (예: "이진 탐색 트리 삽입/삭제 알고리즘 손코딩 및 예외 케이스 점검")');
    buffer.writeln('3. 사용자가 입력하지 않은 교재 출판사, 특정 페이지 번호, 확인되지 않은 기출 경향을 임의로 단정하지 마세요.');
    buffer.writeln('4. 추천 항목은 3~5개로 구성하고, 각 항목의 예상 공부 시간(minutes)은 반드시 15, 30, 45, 60, 90, 120 중 하나여야 합니다.');
    buffer.writeln('5. 각 추천 항목의 "reason"에는 왜 이 항목이 필요한지(예: 이해도 \'어려움\' 집중 공략, 목표 학점 달성을 위한 필수 응용 등)를 명확히 작성하세요.');
    buffer.writeln();

    buffer.writeln('[출력 형식 안내]');
    buffer.writeln('설명이나 인사말, 마크다운 코드블록(```json) 없이 오직 아래 JSON 구조 하나만 정확히 출력하세요:');
    buffer.writeln('주의: JSON 문자열 값 내부에는 실제 줄바꿈을 포함하지 말고 한 줄로 작성하세요. 큰따옴표(") 대신 작은따옴표(\')를 사용하세요.');
    buffer.writeln('{');
    buffer.writeln('  "generalStrategy": "학생의 목표 학점과 남은 기간, 이해도 분포를 반영한 종합적인 학습 조언 (3~4줄)",');
    buffer.writeln('  "chapterTips": [');
    buffer.writeln('    { "chapterName": "단원명", "tip": "해당 단원의 효율적인 공략 방법 1~2줄" }');
    buffer.writeln('  ],');
    buffer.writeln('  "recommendedTasks": [');
    buffer.writeln('    {');
    buffer.writeln('      "title": "구체적인 실천 공부 항목 제목",');
    buffer.writeln('      "minutes": 45,');
    buffer.writeln('      "reason": "추천 이유",');
    buffer.writeln('      "chapterName": "관련 단원명"');
    buffer.writeln('    }');
    buffer.writeln('  ]');
    buffer.writeln('}');

    return buffer.toString();
  }
}
