import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'exam_form_page.dart';
import 'dev_api_test_page.dart';
import 'gemini_proxy_service.dart';
import 'ai_study_recommendation_model.dart';
import 'ai_study_recommendation_dialog.dart';

void main() => runApp(const StepUpApp());

class StepUpApp extends StatelessWidget {
  final GeminiProxyService? proxyService;
  const StepUpApp({super.key, this.proxyService});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'StepUp',
    debugShowCheckedModeBanner: false,
    locale: const Locale('ko', 'KR'),
    supportedLocales: const [Locale('ko', 'KR'), Locale('en', 'US')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFFF6F8FC),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF5278D9)),
    ),
    home: HomePage(proxyService: proxyService),
  );
}

class StudyTask {
  final String id;
  final String examId;
  final String title;
  final int minutes;
  bool done;
  StudyTask({
    required this.id,
    required this.examId,
    required this.title,
    required this.minutes,
    this.done = false,
  });
  Map<String, dynamic> toMap() => {
    'id': id,
    'examId': examId,
    'title': title,
    'minutes': minutes,
    'done': done,
  };
  factory StudyTask.fromMap(Map<String, dynamic> m) => StudyTask(
    id: m['id'] as String? ?? '',
    examId: m['examId'] as String? ?? '',
    title: m['title'] as String? ?? '',
    minutes: (m['minutes'] as num?)?.toInt() ?? 30,
    done: m['done'] == true,
  );
}

class StudySession {
  final String id;
  final String examId;
  final String? taskId;
  final DateTime endedAt;
  final int seconds;
  StudySession({
    required this.id,
    required this.examId,
    required this.endedAt,
    required this.seconds,
    this.taskId,
  });
  Map<String, dynamic> toMap() => {
    'id': id,
    'examId': examId,
    'taskId': taskId,
    'endedAt': endedAt.toIso8601String(),
    'seconds': seconds,
  };
  factory StudySession.fromMap(Map<String, dynamic> m) => StudySession(
    id: m['id'] as String,
    examId: m['examId'] as String,
    taskId: m['taskId'] as String?,
    endedAt: DateTime.parse(m['endedAt'] as String),
    seconds: (m['seconds'] as num).toInt(),
  );
}

class HomePage extends StatefulWidget {
  final GeminiProxyService? proxyService;
  const HomePage({super.key, this.proxyService});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const blue = Color(0xFF5278D9);
  static const navy = Color(0xFF263653);
  final List<ExamInfo> exams = [];
  final List<StudyTask> tasks = [];
  final List<StudySession> sessions = [];
  String? selectedExamId;
  bool loading = true;
  int tab = 0;
  bool isAllView = false;
  String? allViewFilterExamId;
  String? recordsProgressExamId;

  // 개발자 전용 Gemini Proxy 서비스 인스턴스 (메모리 토큰 관리, 테스트 시 외부 주입 가능)
  late final GeminiProxyService proxyService =
      widget.proxyService ?? GeminiProxyService();

  // 파란색 카드에 표시할 시험과 고정 상태
  String? heroExamId;
  String? pinnedExamId;
  Timer? heroTimer;

  List<ExamInfo> get upcomingExams {
    final today = DateUtils.dateOnly(DateTime.now());
    final list = exams
        .where((e) => !DateUtils.dateOnly(e.examDate).isBefore(today))
        .toList();
    list.sort((a, b) {
      final byDate = a.examDate.compareTo(b.examDate);
      return byDate != 0 ? byDate : a.subject.compareTo(b.subject);
    });
    return list;
  }

  ExamInfo? get heroExam {
    final candidates = upcomingExams;
    if (candidates.isEmpty) return null;
    for (final e in candidates) {
      if (e.id == pinnedExamId) return e;
    }
    for (final e in candidates) {
      if (e.id == heroExamId) return e;
    }
    return candidates.first;
  }

  void normalizeHero() {
    final candidates = upcomingExams;
    if (pinnedExamId != null && !candidates.any((e) => e.id == pinnedExamId)) {
      pinnedExamId = null;
    }
    if (candidates.isEmpty) {
      heroExamId = null;
    } else if (pinnedExamId != null) {
      heroExamId = pinnedExamId;
    } else if (!candidates.any((e) => e.id == heroExamId)) {
      heroExamId = candidates.first.id;
    }
  }

  void moveHero(int direction) {
    final candidates = upcomingExams;
    if (candidates.length < 2 || pinnedExamId != null) return;
    final current = candidates.indexWhere((e) => e.id == heroExam?.id);
    final next = (current + direction + candidates.length) % candidates.length;
    setState(() => heroExamId = candidates[next].id);
  }

  Future<void> toggleHeroPin() async {
    final current = heroExam;
    if (current == null) return;
    setState(() {
      if (pinnedExamId == current.id) {
        pinnedExamId = null;
      } else {
        pinnedExamId = current.id;
        heroExamId = current.id;
      }
    });
    final p = await SharedPreferences.getInstance();
    if (pinnedExamId == null) {
      await p.remove('stepup_pinned_exam_id');
    } else {
      await p.setString('stepup_pinned_exam_id', pinnedExamId!);
    }
  }

  @override
  void dispose() {
    heroTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    loadData();
    heroTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (!mounted || loading || pinnedExamId != null || tab != 0) return;
      if (upcomingExams.length < 2) return;
      moveHero(1);
    });
  }

  static int _idCounter = 0;
  String newId() {
    _idCounter++;
    final nowMicros = DateTime.now().microsecondsSinceEpoch;
    return '${nowMicros}_$_idCounter';
  }
  ExamInfo? get selectedExam {
    for (final e in exams) {
      if (e.id == selectedExamId) return e;
    }
    return exams.isEmpty ? null : exams.first;
  }

  List<StudyTask> get currentTasks =>
      tasks.where((t) => t.examId == selectedExam?.id).toList();
  int get completed => currentTasks.where((t) => t.done).length;
  double get progress =>
      currentTasks.isEmpty ? 0 : completed / currentTasks.length;

  List<StudyTask> get progressTasks {
    if (!isAllView) {
      return currentTasks;
    }
    if (allViewFilterExamId != null) {
      return tasks.where((t) => t.examId == allViewFilterExamId).toList();
    }
    final registeredIds = exams.map((e) => e.id).toSet();
    return tasks.where((t) => registeredIds.contains(t.examId)).toList();
  }

  int get progressCompleted => progressTasks.where((t) => t.done).length;

  double get progressRate =>
      progressTasks.isEmpty ? 0.0 : progressCompleted / progressTasks.length;

  String get progressTitle {
    if (!isAllView) {
      return selectedExam != null ? '학습 진행률 · ${selectedExam!.subject}' : '학습 진행률';
    }
    if (allViewFilterExamId != null) {
      final exam = exams.where((e) => e.id == allViewFilterExamId).firstOrNull;
      return exam != null ? '학습 진행률 · ${exam.subject}' : '학습 진행률';
    }
    return '학습 진행률 · 전체 과목';
  }

  int get progressDailyMinutes {
    if (!isAllView) {
      return selectedExam?.dailyStudyMinutes ?? 0;
    }
    if (allViewFilterExamId != null) {
      final exam = exams.where((e) => e.id == allViewFilterExamId).firstOrNull;
      return exam?.dailyStudyMinutes ?? 0;
    }
    return exams.fold<int>(0, (sum, e) => sum + e.dailyStudyMinutes);
  }

  String get progressHelperText {
    if (!isAllView) {
      return '현재는 선택한 과목의 전체 항목 완료율이에요.';
    }
    if (allViewFilterExamId != null) {
      final exam = exams.where((e) => e.id == allViewFilterExamId).firstOrNull;
      return '${exam?.subject ?? '선택한 과목'}의 전체 항목 완료율이에요.';
    }
    return '전체 등록 과목의 종합 항목 완료율이에요.';
  }

  List<StudyTask> get recordsProgressTasks {
    if (recordsProgressExamId == null) {
      final registeredIds = exams.map((e) => e.id).toSet();
      return tasks.where((t) => registeredIds.contains(t.examId)).toList();
    }
    return tasks.where((t) => t.examId == recordsProgressExamId).toList();
  }

  int get recordsProgressCompleted =>
      recordsProgressTasks.where((t) => t.done).length;

  double get recordsProgressRate => recordsProgressTasks.isEmpty
      ? 0.0
      : recordsProgressCompleted / recordsProgressTasks.length;

  String get recordsProgressTitle {
    if (recordsProgressExamId == null) {
      return '학습 진행률 · 전체 과목';
    }
    final exam = exams.where((e) => e.id == recordsProgressExamId).firstOrNull;
    return exam != null ? '학습 진행률 · ${exam.subject}' : '학습 진행률';
  }

  int get recordsProgressDailyMinutes {
    if (recordsProgressExamId == null) {
      return exams.fold<int>(0, (sum, e) => sum + e.dailyStudyMinutes);
    }
    final exam = exams.where((e) => e.id == recordsProgressExamId).firstOrNull;
    return exam?.dailyStudyMinutes ?? 0;
  }

  String get recordsProgressHelperText {
    if (recordsProgressExamId == null) {
      return '전체 등록 과목의 종합 항목 완료율이에요.';
    }
    final exam = exams.where((e) => e.id == recordsProgressExamId).firstOrNull;
    return '${exam?.subject ?? '선택한 과목'}의 전체 항목 완료율이에요.';
  }

  Future<void> loadData() async {
    try {
      final p = await SharedPreferences.getInstance();
      final savedExams = p.getString('stepup_exams_v2');
      final savedTasks = p.getString('stepup_tasks_v2');
      pinnedExamId = p.getString('stepup_pinned_exam_id');
      final savedSessions = p.getString('stepup_sessions_v1');
      if (savedSessions != null) {
        for (final raw in jsonDecode(savedSessions) as List) {
          sessions.add(
            StudySession.fromMap(Map<String, dynamic>.from(raw as Map)),
          );
        }
      }
      if (savedExams != null) {
        for (final raw in jsonDecode(savedExams) as List) {
          exams.add(ExamInfo.fromMap(Map<String, dynamic>.from(raw as Map)));
        }
        if (savedTasks != null) {
          final loadedList = <StudyTask>[];
          final seenTaskIds = <String>{};
          bool hasDuplicateIds = false;
          for (final raw in jsonDecode(savedTasks) as List) {
            final task = StudyTask.fromMap(Map<String, dynamic>.from(raw as Map));
            if (seenTaskIds.contains(task.id)) {
              hasDuplicateIds = true;
              // 기존 공부 항목 데이터는 절대 삭제/유실하지 않고, 고유한 ID로 재할당하여 중복을 안전하게 치유
              final healedTask = StudyTask(
                id: newId(),
                examId: task.examId,
                title: task.title,
                minutes: task.minutes,
                done: task.done,
              );
              loadedList.add(healedTask);
              seenTaskIds.add(healedTask.id);
            } else {
              loadedList.add(task);
              seenTaskIds.add(task.id);
            }
          }
          tasks.addAll(loadedList);
          if (hasDuplicateIds) {
            // 중복 치유된 목록을 SharedPreferences에 다시 저장
            await persist();
          }
        }
      } else {
        // 기존 단일 시험 데이터를 한 번만 가져오기
        final old = p.getString('stepup_exam');
        if (old != null) {
          final legacy = ExamInfo.fromMap(
            Map<String, dynamic>.from(jsonDecode(old) as Map),
          );
          final imported = ExamInfo(
            id: newId(),
            subject: legacy.subject,
            grade: legacy.grade,
            examDate: legacy.examDate,
            dailyStudyMinutes: legacy.dailyStudyMinutes,
            chapters: legacy.chapters,
          );
          exams.add(imported);
          List<dynamic> oldDone = [];
          try {
            oldDone = jsonDecode(p.getString('stepup_tasks') ?? '[]') as List;
          } catch (_) {}
          for (var i = 0; i < imported.chapters.length; i++) {
            tasks.add(
              StudyTask(
                id: '${imported.id}_$i',
                examId: imported.id,
                title: '${imported.chapters[i].name} 학습',
                minutes: (imported.dailyStudyMinutes / imported.chapters.length)
                    .round(),
                done: i < oldDone.length && oldDone[i] == true,
              ),
            );
          }
          await persist();
        }
      }
      if (exams.isNotEmpty) selectedExamId = exams.first.id;
      normalizeHero();
    } catch (e) {
      debugPrint('데이터 불러오기 실패: $e');
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> persist() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      'stepup_exams_v2',
      jsonEncode(exams.map((e) => e.toMap()).toList()),
    );
    await p.setString(
      'stepup_tasks_v2',
      jsonEncode(tasks.map((e) => e.toMap()).toList()),
    );
    await p.setString(
      'stepup_sessions_v1',
      jsonEncode(sessions.map((e) => e.toMap()).toList()),
    );
  }

  Future<void> openExam({ExamInfo? initial}) async {
    final result = await Navigator.push<ExamInfo>(
      context,
      MaterialPageRoute(builder: (_) => ExamFormPage(initial: initial)),
    );
    if (result == null) return;
    setState(() {
      if (initial == null) {
        // 시험 범위는 AI 계획 생성의 입력 자료로만 저장한다.
        // 공부할 항목은 사용자가 별도로 추가한다.
        exams.add(result);
      } else {
        final index = exams.indexWhere((e) => e.id == initial.id);
        if (index >= 0) exams[index] = result;
        // 시험 범위를 수정해도 기존 공부할 항목은 변경하지 않는다.
      }
      selectedExamId = result.id;
      normalizeHero();
    });
    await persist();
  }

  Future<void> deleteExam(ExamInfo exam) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('시험 삭제'),
        content: Text('${exam.subject} 시험과 연결된 공부 항목을 모두 삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    setState(() {
      exams.removeWhere((e) => e.id == exam.id);
      tasks.removeWhere((t) => t.examId == exam.id);
      sessions.removeWhere((t) => t.examId == exam.id);
      selectedExamId = exams.isEmpty ? null : exams.first.id;
      if (allViewFilterExamId == exam.id) {
        allViewFilterExamId = null;
      }
      if (recordsProgressExamId == exam.id) {
        recordsProgressExamId = null;
      }
      normalizeHero();
    });
    await persist();
    final p = await SharedPreferences.getInstance();
    await p.remove('stepup_timer_${exam.id}');
    if (pinnedExamId == null) {
      await p.remove('stepup_pinned_exam_id');
    }
  }

  Future<void> deleteTask(StudyTask task) async {
    setState(() => tasks.remove(task));
    await persist();
    final p = await SharedPreferences.getInstance();
    final timerKey = 'stepup_timer_${task.examId}';
    final raw = p.getString(timerKey);
    if (raw != null) {
      try {
        final m = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        if (m['taskId'] == task.id) {
          m['taskId'] = null;
          await p.setString(timerKey, jsonEncode(m));
        }
      } catch (_) {}
    }
  }

  Future<void> addTask({StudyTask? initial, String? defaultExamId}) async {
    if (exams.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('먼저 시험을 등록해 주세요.')));
      return;
    }
    String draftTitle = initial?.title ?? '';
    String examId = initial?.examId ??
        defaultExamId ??
        selectedExam?.id ??
        exams.first.id;
    int minutes = initial?.minutes ?? 30;
    final result = await showDialog<StudyTask>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          title: Text(initial == null ? '공부할 항목 추가' : '공부할 항목 수정'),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: examId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: '과목'),
                    items: exams
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.id,
                            child: Text(
                              e.subject,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) update(() => examId = v);
                    },
                  ),
                  TextFormField(
                    initialValue: draftTitle,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: '공부할 내용',
                      hintText: '예: 위젯 상태 관리 복습',
                    ),
                    onChanged: (v) => draftTitle = v,
                  ),
                  DropdownButtonFormField<int>(
                    value: minutes,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: '예상 시간'),
                    items: [15, 30, 45, 60, 90, 120]
                        .map(
                          (n) => DropdownMenuItem(value: n, child: Text('$n분')),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) update(() => minutes = v);
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () {
                final title = draftTitle.trim();
                if (title.isEmpty) return;
                Navigator.pop(
                  ctx,
                  StudyTask(
                    id: initial?.id ?? newId(),
                    examId: examId,
                    title: title,
                    minutes: minutes,
                    done: initial?.done ?? false,
                  ),
                );
              },
              child: Text(initial == null ? '추가' : '저장'),
            ),
          ],
        ),
      ),
    );
    if (result == null) return;
    setState(() {
      if (initial == null) {
        tasks.add(result);
      } else {
        final index = tasks.indexWhere((t) => t.id == initial.id);
        if (index >= 0) tasks[index] = result;
      }
      selectedExamId = result.examId;
    });
    await persist();
  }

  Future<void> requestAiRecommendation() async {
    // 1. 현재 선택된 시험 과목 확인 (시험이 없으면 등록 안내 및 API 호출 방지)
    final exam = selectedExam;
    if (exam == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('먼저 시험을 등록해 주세요.')),
      );
      return;
    }

    // 2. 메모리 토큰 확인 (없는 경우에만 입력 다이얼로그 띄움)
    final provider = proxyService.tokenProvider;
    if (provider.getToken() == null || provider.getToken()!.isEmpty) {
      String draftToken = '';
      final entered = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('AI 학습 코치 인증'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Gemini 중계 서버 접속을 위한 TEST_TOKEN을 입력해 주세요.\n(입력한 토큰은 런타임 메모리에만 보관됩니다.)',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: '',
                autofocus: true,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'TEST_TOKEN',
                  border: OutlineInputBorder(),
                ),
                onChanged: (val) => draftToken = val,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () {
                final text = draftToken.trim();
                if (text.isEmpty) return;
                if (provider is MemoryTokenProvider) {
                  provider.setToken(text);
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('확인'),
            ),
          ],
        ),
      );
      if (entered != true) return;
    }

    // 3. 단일 AI 맞춤형 추천 다이얼로그 열기 (현재 선택된 시험 과목 데이터 및 해당 과목의 기존 할일만 프롬프트에 반영)
    if (!mounted) return;
    final targetExamId = exam.id;
    final currentTitles = tasks.where((t) => t.examId == targetExamId).map((t) => t.title).toList();
    final days = daysUntil(exam.examDate);

    final prompt = AiStudyRecommendation.buildStructuredExamPrompt(
      exam: exam,
      daysLeft: days,
      existingTaskTitles: currentTitles,
    );

    final selectedTasks = await showDialog<List<AiRecommendedTask>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AiStudyRecommendationDialog(
        exam: exam,
        daysLeft: days,
        proxyService: proxyService,
        prompt: prompt,
        existingTaskTitles: currentTitles,
      ),
    );

    if (!mounted) return;

    // 추천 요청 중 사용자가 다른 시험을 선택했을 경우 방어
    if (selectedExamId != targetExamId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('시험 선택이 변경되어 추천 결과가 반영되지 않았습니다.')),
      );
      return;
    }

    // 선택한 AI 추천 항목을 해당 시험의 공부 목록(StudyTask)에 등록
    if (selectedTasks != null && selectedTasks.isNotEmpty) {
      int addedCount = 0;
      setState(() {
        for (final item in selectedTasks) {
          // 중복 등록 방지 (제목 기준 대소문자 및 공백 무시)
          final isDuplicate = tasks.any(
            (t) =>
                t.examId == targetExamId &&
                t.title.trim().toLowerCase() == item.title.trim().toLowerCase(),
          );

          if (!isDuplicate) {
            tasks.add(
              StudyTask(
                id: newId(),
                examId: targetExamId,
                title: item.title.trim(),
                minutes: item.minutes,
                done: false,
              ),
            );
            addedCount++;
          }
        }
        selectedExamId = targetExamId;
      });

      // SharedPreferences(stepup_tasks_v2)에 영구 저장
      await persist();

      if (!mounted) return;
      if (addedCount > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$addedCount개의 AI 추천 항목이 공부 목록에 추가되었습니다.'),
            backgroundColor: blue,
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('선택한 항목이 이미 공부 목록에 등록되어 있습니다.'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> openTimer() async {
    final exam = selectedExam;
    if (exam == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('먼저 시험을 등록해 주세요.')));
      return;
    }
    final results = await Navigator.push<List<StudySession>>(
      context,
      MaterialPageRoute(
        builder: (_) => StudyTimerPage(exam: exam, tasks: currentTasks),
      ),
    );
    if (results == null || results.isEmpty) return;
    setState(() => sessions.addAll(results));
    await persist();
  }

  String formatDuration(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final sec = seconds % 60;
    return h > 0 ? '$h시간 $m분 $sec초' : '$m분 $sec초';
  }

  String formatSubjectStudyTime(int seconds) {
    if (seconds <= 0) return '0분';
    final m = seconds ~/ 60;
    final h = m ~/ 60;
    final remM = m % 60;
    final sec = seconds % 60;
    if (h > 0) return remM > 0 ? '$h시간 $remM분' : '$h시간';
    if (m > 0) return '$m분';
    return '$sec초';
  }

  Widget subjectStudyTimeCard() {
    int maxSec = 0;
    for (final e in exams) {
      final s = sessions
          .where((r) => r.examId == e.id)
          .fold<int>(0, (sum, r) => sum + r.seconds);
      if (s > maxSec) maxSec = s;
    }

    return panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '과목별 공부 시간',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              if (maxSec > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDF1FF),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '최다: ${formatSubjectStudyTime(maxSec)}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: blue,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (exams.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  '등록된 시험 과목이 없어요. 먼저 시험을 등록해 주세요.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ),
            )
          else ...[
            ...exams.map((exam) {
              final examSec = sessions
                  .where((r) => r.examId == exam.id)
                  .fold<int>(0, (sum, r) => sum + r.seconds);
              final ratio = maxSec == 0 ? 0.0 : examSec / maxSec;
              final timeText = formatSubjectStudyTime(examSec);

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            exam.subject,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: navy,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeText,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: examSec > 0 ? blue : const Color(0xFF8A99B5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final barWidth = constraints.maxWidth;
                        return Stack(
                          children: [
                            Container(
                              height: 10,
                              width: barWidth,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEDF1F8),
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              height: 10,
                              width: barWidth * ratio,
                              decoration: BoxDecoration(
                                gradient: ratio > 0
                                    ? const LinearGradient(
                                        colors: [Color(0xFF6B8DE8), blue],
                                      )
                                    : null,
                                color: ratio == 0 ? Colors.transparent : null,
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              );
            }),
            if (sessions.isEmpty || maxSec == 0)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  '아직 기록된 공부 시간이 없어요. 타이머로 공부를 시작해 보세요!',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget recordsCard() => panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '실제 공부 시간 기록',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: navy,
          ),
        ),
        const SizedBox(height: 12),
        if (sessions.isEmpty) const Text('아직 공부 기록이 없어요.'),
        ...sessions.reversed.map((r) {
          final exam = exams.where((e) => e.id == r.examId);
          final task = tasks.where((t) => t.id == r.taskId);
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            title: Text(
              '${exam.isEmpty ? '삭제된 과목' : exam.first.subject} · '
              '${task.isEmpty ? '자유 공부' : task.first.title}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${r.endedAt.year}.${r.endedAt.month}.${r.endedAt.day} '
              '${r.endedAt.hour.toString().padLeft(2, '0')}:${r.endedAt.minute.toString().padLeft(2, '0')}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(formatDuration(r.seconds)),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: '기록 삭제',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    setState(() => sessions.remove(r));
                    await persist();
                  },
                ),
              ],
            ),
          );
        }),
        const Divider(),
        Text(
          '총 공부 시간: ${formatDuration(sessions.fold<int>(0, (sum, r) => sum + r.seconds))}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ],
    ),
  );

  int daysUntil(DateTime date) =>
      DateUtils.dateOnly(date)
          .difference(DateUtils.dateOnly(DateTime.now()))
          .inDays;
  String dday(DateTime date) {
    final n = daysUntil(date);
    return n == 0
        ? 'D-DAY'
        : n > 0
        ? 'D-$n'
        : 'D+${-n}';
  }

  Widget panel({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: const Color(0xFFE8EDF5)),
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 850;
        return Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                if (wide) sidebar(),
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 74,
                        color: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Row(
                          children: [
                            if (!wide) ...[
                              const Icon(Icons.trending_up, color: blue),
                              const SizedBox(width: 8),
                              const Text(
                                'StepUp',
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                            const Spacer(),
                            IconButton(
                              tooltip: 'Gemini API 연동 검증 (개발자용)',
                              icon: const Icon(Icons.psychology_outlined, color: blue),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => DevApiTestPage(
                                      proxyService: proxyService,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.notifications_none, color: navy),
                            const SizedBox(width: 20),
                            const CircleAvatar(
                              backgroundColor: Color(0xFFE9EEFF),
                              child: Icon(Icons.person, color: blue),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.all(wide ? 32 : 16),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1150),
                              child: dashboard(wide),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: !wide
              ? NavigationBar(
                  selectedIndex: tab,
                  onDestinationSelected: (i) => setState(() {
                    tab = i;
                    if (i == 2) recordsProgressExamId = null;
                  }),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      label: '홈',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.calendar_month_outlined),
                      label: '공부 계획',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.bar_chart_outlined),
                      label: '공부 기록',
                    ),
                  ],
                )
              : null,
        );
      },
    );
  }

  Widget sidebar() => Material(
    color: Colors.white,
    child: Container(
      width: 240,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Row(
            children: [
              Icon(Icons.trending_up, color: blue, size: 28),
              SizedBox(width: 10),
              Text(
                'StepUp',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: navy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 44),
          ...['홈', '공부 계획', '공부 기록'].asMap().entries.map(
            (e) => ListTile(
              selected: tab == e.key,
              selectedTileColor: const Color(0xFFEDF1FF),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              leading: Icon(
                [Icons.home, Icons.calendar_month, Icons.bar_chart][e.key],
              ),
              title: Text(e.value),
              onTap: () => setState(() {
                tab = e.key;
                if (e.key == 2) recordsProgressExamId = null;
              }),
            ),
          ),
          const Spacer(),
          const Text(
            'Small Steps, Big Growth.',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    ),
  );

  Widget dashboard(bool wide) {
    if (tab == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '공부 계획',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 20),
          examList(),
          const SizedBox(height: 20),
          todayTasks(),
        ],
      );
    }
    if (tab == 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '공부 기록',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 20),
          recordsProgressCard(),
          const SizedBox(height: 14),
          subjectStudyTimeCard(),
          const SizedBox(height: 14),
          recordsCard(),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '안녕하세요, 오늘도 한 걸음 성장해 볼까요? 👋',
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 7),
        const Text(
          '오늘의 공부를 시작해 봐요!',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w800,
            color: navy,
          ),
        ),
        const SizedBox(height: 23),
        examHero(),
        const SizedBox(height: 22),
        examList(),
        const SizedBox(height: 22),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: todayTasks()),
              const SizedBox(width: 20),
              Expanded(flex: 4, child: progressCard()),
            ],
          )
        else ...[
          todayTasks(),
          const SizedBox(height: 20),
          progressCard(),
        ],
        const SizedBox(height: 25),
      ],
    );
  }

  Widget examHero() {
    final e = heroExam;
    final candidates = upcomingExams;
    final index = e == null ? -1 : candidates.indexWhere((x) => x.id == e.id);
    final isPinned = e != null && pinnedExamId == e.id;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(27),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(colors: [Color(0xFF30456F), blue]),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'UPCOMING EXAM',
                  style: TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              if (e != null)
                TextButton.icon(
                  onPressed: toggleHeroPin,
                  icon: Icon(
                    isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                    color: Colors.white,
                    size: 18,
                  ),
                  label: Text(
                    isPinned ? '고정 해제' : '이 과목 고정',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: Column(
              key: ValueKey(e?.id ?? 'empty'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e?.subject ?? (exams.isEmpty ? '시험을 등록해 주세요' : '예정된 시험이 없어요'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  e == null
                      ? '새 시험을 등록하면 일정이 표시돼요.'
                      : '목표 학점 ${e.grade} · 시험일 ${e.examDate.month}월 ${e.examDate.day}일',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 18,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      e == null ? 'D-?' : dday(e.examDate),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 42,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => openExam(initial: e),
                      icon: Icon(
                        e == null ? Icons.add : Icons.edit,
                        color: Colors.white,
                      ),
                      label: Text(
                        e == null ? '시험 등록' : '정보 수정',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (candidates.length > 1) ...[
            const SizedBox(height: 15),
            Row(
              children: [
                IconButton(
                  tooltip: '이전 시험',
                  onPressed: isPinned ? null : () => moveHero(-1),
                  icon: const Icon(Icons.chevron_left),
                  color: Colors.white,
                  disabledColor: Colors.white38,
                ),
                Text(
                  '${index + 1} / ${candidates.length}',
                  style: const TextStyle(color: Colors.white),
                ),
                IconButton(
                  tooltip: '다음 시험',
                  onPressed: isPinned ? null : () => moveHero(1),
                  icon: const Icon(Icons.chevron_right),
                  color: Colors.white,
                  disabledColor: Colors.white38,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget examList() => panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          children: [
            const Text(
              '나의 시험 일정',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            FilledButton.icon(
              onPressed: () => openExam(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('새 시험 등록'),
            ),
          ],
        ),
        const SizedBox(height: 15),
        if (exams.isEmpty)
          const Text('아직 등록한 시험이 없어요.', style: TextStyle(color: Colors.grey)),
        ...([...exams]..sort((a, b) {
              final today = DateUtils.dateOnly(DateTime.now());
              final aPast = DateUtils.dateOnly(a.examDate).isBefore(today);
              final bPast = DateUtils.dateOnly(b.examDate).isBefore(today);
              if (aPast != bPast) return aPast ? 1 : -1;
              final byDate = a.examDate.compareTo(b.examDate);
              return byDate != 0 ? byDate : a.subject.compareTo(b.subject);
            }))
            .map(
              (e) => Card(
                color: e.id == selectedExam?.id
                    ? const Color(0xFFEDF1FF)
                    : Colors.white,
                child: ListTile(
                  onTap: () => setState(() {
                    selectedExamId = e.id;
                    isAllView = false;
                  }),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  horizontalTitleGap: 10,
                  leading: const Icon(Icons.menu_book, color: blue),
                  title: Text(
                    e.subject,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '목표 ${e.grade} · ${e.examDate.month}월 ${e.examDate.day}일 · ${e.chapters.length}개 단원',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        dday(e.examDate),
                        style: const TextStyle(
                          color: blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: '수정',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => openExam(initial: e),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: '삭제',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => deleteExam(e),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    ),
  );

  Widget todayTasks() => panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  '공부할 항목',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F4FA),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.all(3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          if (isAllView) {
                            setState(() => isAllView = false);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: !isAllView ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: !isAllView
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.06),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            '개별 보기',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: !isAllView
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: !isAllView ? blue : const Color(0xFF718096),
                            ),
                          ),
                        ),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          if (!isAllView) {
                            setState(() => isAllView = true);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isAllView ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: isAllView
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.06),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            '전체 보기',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isAllView
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isAllView ? blue : const Color(0xFF718096),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!isAllView)
                  FilledButton.icon(
                    onPressed: requestAiRecommendation,
                    icon: const Icon(Icons.auto_awesome, size: 16),
                    label: const Text('AI 추천받기'),
                    style: FilledButton.styleFrom(
                      backgroundColor: blue,
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: () => addTask(
                    defaultExamId: isAllView
                        ? (allViewFilterExamId ?? selectedExamId ?? (exams.isNotEmpty ? exams.first.id : null))
                        : selectedExamId,
                  ),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('할 일 추가'),
                ),
              ],
            ),
          ],
        ),
        if (!isAllView)
          _buildIndividualView()
        else
          _buildAllView(),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: openTimer,
            icon: const Icon(Icons.play_arrow),
            label: const Text('공부 시작하기'),
          ),
        ),
      ],
    ),
  );

  Widget _buildIndividualView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (selectedExam != null) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F8FC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE8EDF5)),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  constraints: const BoxConstraints(maxWidth: 220),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: blue,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    selectedExam!.subject,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDF1FF),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '목표 ${selectedExam!.grade}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: blue,
                    ),
                  ),
                ),
                Text(
                  dday(selectedExam!.examDate),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: dday(selectedExam!.examDate) == 'D-DAY'
                        ? const Color(0xFFE05252)
                        : const Color(0xFF4A5568),
                  ),
                ),
                const Text(
                  '·',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
                Text(
                  '하루 가능 시간: ${selectedExam!.dailyStudyMinutes}분',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF5A6B87),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          const SizedBox(height: 6),
          const Text(
            '시험을 등록하면 공부 항목을 만들 수 있어요.',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
        const SizedBox(height: 15),
        if (currentTasks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.assignment_outlined, size: 36, color: Colors.grey[400]),
                  const SizedBox(height: 8),
                  const Text(
                    '아직 공부할 항목이 없어요. AI 추천을 받거나 직접 추가해 보세요.',
                    style: TextStyle(color: Color(0xFF6B7A99), fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ...currentTasks.map(
          (t) => Card(
            color: Colors.white,
            child: CheckboxListTile(
              value: t.done,
              activeColor: blue,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 2,
              ),
              title: Text(
                t.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  decoration: t.done ? TextDecoration.lineThrough : null,
                ),
              ),
              subtitle: Text('${t.minutes}분'),
              secondary: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.edit_outlined, size: 19),
                    tooltip: '항목 수정',
                    onPressed: () => addTask(initial: t, defaultExamId: selectedExamId),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close, size: 18),
                    tooltip: '항목 삭제',
                    onPressed: () => deleteTask(t),
                  ),
                ],
              ),
              onChanged: (v) async {
                setState(() => t.done = v ?? false);
                await persist();
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAllView() {
    if (exams.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.assignment_outlined, size: 36, color: Colors.grey[400]),
              const SizedBox(height: 8),
              const Text(
                '등록된 시험이 없어요. 먼저 시험을 등록해 주세요.',
                style: TextStyle(color: Color(0xFF6B7A99), fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final displayedExams = allViewFilterExamId == null
        ? exams
        : exams.where((e) => e.id == allViewFilterExamId).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),

        // 과목별 필터 가로 스크롤 바
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('전체'),
                selected: allViewFilterExamId == null,
                onSelected: (selected) {
                  if (selected) setState(() => allViewFilterExamId = null);
                },
                selectedColor: const Color(0xFFEDF1FF),
                labelStyle: TextStyle(
                  color: allViewFilterExamId == null ? blue : navy,
                  fontWeight: allViewFilterExamId == null
                      ? FontWeight.bold
                      : FontWeight.normal,
                  fontSize: 13,
                ),
                side: BorderSide(
                  color: allViewFilterExamId == null
                      ? blue
                      : const Color(0xFFDDE3EC),
                ),
              ),
              const SizedBox(width: 8),
              ...exams.map((e) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(e.subject),
                      selected: allViewFilterExamId == e.id,
                      onSelected: (selected) {
                        setState(() {
                          allViewFilterExamId = selected ? e.id : null;
                        });
                      },
                      selectedColor: const Color(0xFFEDF1FF),
                      labelStyle: TextStyle(
                        color: allViewFilterExamId == e.id ? blue : navy,
                        fontWeight: allViewFilterExamId == e.id
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: 13,
                      ),
                      side: BorderSide(
                        color: allViewFilterExamId == e.id
                            ? blue
                            : const Color(0xFFDDE3EC),
                      ),
                    ),
                  )),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 과목별 그룹 렌더링
        ...displayedExams.map((exam) {
          final examTasks = tasks.where((t) => t.examId == exam.id).toList();
          final total = examTasks.length;
          final done = examTasks.where((t) => t.done).length;
          final percent = total == 0 ? 0 : ((done / total) * 100).round();
          final progressValue = total == 0 ? 0.0 : done / total;

          return Container(
            margin: const EdgeInsets.only(bottom: 18),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFBFDFF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE8EDF5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. 과목 정보 & 진행률 텍스트
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exam.subject,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: navy,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEDF1FF),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '목표 ${exam.grade}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: blue,
                                  ),
                                ),
                              ),
                              Text(
                                dday(exam.examDate),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: dday(exam.examDate) == 'D-DAY'
                                      ? const Color(0xFFE05252)
                                      : const Color(0xFF4A5568),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$done/$total개 ($percent%)',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // 2. 작은 가로 진행바
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progressValue,
                    minHeight: 6,
                    backgroundColor: const Color(0xFFE8EEF8),
                    valueColor: const AlwaysStoppedAnimation<Color>(blue),
                  ),
                ),
                const SizedBox(height: 12),

                // 3. 과목별 공부 항목 목록
                if (examTasks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Center(
                      child: Text(
                        '아직 등록된 공부 항목이 없어요',
                        style: TextStyle(color: Colors.grey[500], fontSize: 13),
                      ),
                    ),
                  )
                else
                  ...examTasks.map(
                    (t) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      color: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: const BorderSide(color: Color(0xFFE8EDF5)),
                      ),
                      child: CheckboxListTile(
                        value: t.done,
                        activeColor: blue,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 1,
                        ),
                        title: Text(
                          t.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            decoration:
                                t.done ? TextDecoration.lineThrough : null,
                            color: t.done ? Colors.grey : navy,
                          ),
                        ),
                        subtitle: Text(
                          '${t.minutes}분',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF718096),
                          ),
                        ),
                        secondary: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              tooltip: '항목 수정',
                              onPressed: () => addTask(
                                initial: t,
                                defaultExamId: exam.id,
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.close, size: 17),
                              tooltip: '항목 삭제',
                              onPressed: () => deleteTask(t),
                            ),
                          ],
                        ),
                        onChanged: (v) async {
                          setState(() => t.done = v ?? false);
                          await persist();
                        },
                      ),
                    ),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget progressCard() {
    final title = progressTitle;
    final pRate = progressRate;
    final doneCount = progressCompleted;
    final totalCount = progressTasks.length;
    final dailyMin = progressDailyMinutes;
    final helper = progressHelperText;

    return panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: SizedBox(
              width: 150,
              height: 150,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: pRate,
                    strokeWidth: 12,
                    backgroundColor: const Color(0xFFEDF0F5),
                    valueColor: const AlwaysStoppedAnimation<Color>(blue),
                  ),
                  Center(
                    child: Text(
                      '${(pRate * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('완료한 학습  $doneCount / $totalCount개'),
          const SizedBox(height: 9),
          Text(
            isAllView && allViewFilterExamId == null
                ? '하루 공부 가능 시간 합계  $dailyMin분'
                : '하루 공부 가능 시간  $dailyMin분',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 12),
          Text(
            helper,
            style: const TextStyle(color: Colors.grey, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget recordsProgressCard() {
    final title = recordsProgressTitle;
    final pRate = recordsProgressRate;
    final doneCount = recordsProgressCompleted;
    final totalCount = recordsProgressTasks.length;
    final dailyMin = recordsProgressDailyMinutes;
    final helper = recordsProgressHelperText;

    final validDropdownValue =
        exams.any((e) => e.id == recordsProgressExamId)
            ? recordsProgressExamId
            : null;

    return panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              return SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F4FA),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFD9E2EC)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String?>(
                          key: const ValueKey('records_progress_dropdown'),
                          value: validDropdownValue,
                          icon: const Icon(Icons.arrow_drop_down, color: navy),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: navy,
                          ),
                          isDense: true,
                          onChanged: (val) {
                            setState(() {
                              recordsProgressExamId = val;
                            });
                          },
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('전체 과목'),
                            ),
                            ...exams.map(
                              (e) => DropdownMenuItem<String?>(
                                value: e.id,
                                child: Text(
                                  e.subject,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          Center(
            child: SizedBox(
              width: 150,
              height: 150,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: pRate,
                    strokeWidth: 12,
                    backgroundColor: const Color(0xFFEDF0F5),
                    valueColor: const AlwaysStoppedAnimation<Color>(blue),
                  ),
                  Center(
                    child: Text(
                      '${(pRate * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('완료한 학습  $doneCount / $totalCount개'),
          const SizedBox(height: 9),
          Text(
            recordsProgressExamId == null
                ? '하루 공부 가능 시간 합계  $dailyMin분'
                : '하루 공부 가능 시간  $dailyMin분',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 12),
          Text(
            helper,
            style: const TextStyle(color: Colors.grey, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class StudyTimerPage extends StatefulWidget {
  final ExamInfo exam;
  final List<StudyTask> tasks;
  const StudyTimerPage({super.key, required this.exam, required this.tasks});
  @override
  State<StudyTimerPage> createState() => _StudyTimerPageState();
}

class _StudyTimerPageState extends State<StudyTimerPage>
    with WidgetsBindingObserver {
  static const blue = Color(0xFF5278D9);
  Timer? ticker;
  final Stopwatch stopwatch = Stopwatch();
  final Map<String, int> taskAccumulatedSeconds = {};
  bool running = false;
  String? taskId;
  bool ready = false;

  String get storageKey => 'stepup_timer_${widget.exam.id}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    restoreTimer();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !running) return;
      setState(() {});
      saveSnapshot();
    });
  }

  int get seconds {
    final key = taskId ?? '';
    final base = taskAccumulatedSeconds[key] ?? 0;
    return base + (running ? stopwatch.elapsed.inSeconds : 0);
  }

  int get totalSessionSeconds {
    int sum = 0;
    for (final entry in taskAccumulatedSeconds.entries) {
      sum += entry.value;
    }
    if (running) {
      sum += stopwatch.elapsed.inSeconds;
    }
    return sum;
  }

  void switchTask(String? newTaskId) {
    if (taskId == newTaskId) return;

    setState(() {
      // 1. 현재 진행 중인 항목의 시간 누적 및 타이머 정지
      if (running) {
        final currentKey = taskId ?? '';
        taskAccumulatedSeconds[currentKey] =
            (taskAccumulatedSeconds[currentKey] ?? 0) +
            stopwatch.elapsed.inSeconds;
        stopwatch.stop();
        stopwatch.reset();
        running = false;
      }

      // 2. 새로운 항목으로 변경 (새 항목은 0초 또는 이전 누적 시간부터 일시정지 상태로 대기)
      taskId = newTaskId;
    });
    saveSnapshot();
  }

  Future<void> restoreTimer() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(storageKey);
    if (raw != null) {
      try {
        final m = Map<String, dynamic>.from(jsonDecode(raw) as Map);

        // 1. 항목별 누적 시간 복원
        if (m['taskSeconds'] != null) {
          final rawMap = Map<String, dynamic>.from(m['taskSeconds'] as Map);
          for (final entry in rawMap.entries) {
            taskAccumulatedSeconds[entry.key] = (entry.value as num).toInt();
          }
        } else if (m['seconds'] != null) {
          final legSeconds = (m['seconds'] as num).toInt();
          final legTaskId = m['taskId'] as String?;
          taskAccumulatedSeconds[legTaskId ?? ''] = legSeconds;
        }

        // 2. 현재 선택된 taskId 복원
        final savedTaskId = (m['currentTaskId'] ?? m['taskId']) as String?;
        if (savedTaskId != null &&
            widget.tasks.where((t) => t.id == savedTaskId).length == 1) {
          taskId = savedTaskId;
        } else {
          taskId = null;
        }
      } catch (_) {}
    }
    if (mounted) setState(() => ready = true);
  }

  Future<void> saveSnapshot() async {
    final p = await SharedPreferences.getInstance();
    final currentKey = taskId ?? '';
    final currentRunningSec = running ? stopwatch.elapsed.inSeconds : 0;
    final snapshotMap = Map<String, int>.from(taskAccumulatedSeconds);
    if (currentRunningSec > 0) {
      snapshotMap[currentKey] =
          (snapshotMap[currentKey] ?? 0) + currentRunningSec;
    }

    await p.setString(
      storageKey,
      jsonEncode({
        'currentTaskId': taskId,
        'taskSeconds': snapshotMap,
        'seconds': snapshotMap[currentKey] ?? 0,
        'taskId': taskId,
      }),
    );
  }

  void toggleTimer() {
    setState(() {
      final currentKey = taskId ?? '';
      if (running) {
        taskAccumulatedSeconds[currentKey] =
            (taskAccumulatedSeconds[currentKey] ?? 0) +
            stopwatch.elapsed.inSeconds;
        stopwatch.stop();
        stopwatch.reset();
        running = false;
      } else {
        stopwatch.start();
        running = true;
      }
    });
    saveSnapshot();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && running) toggleTimer();
  }

  Future<void> finish() async {
    if (running) {
      final currentKey = taskId ?? '';
      taskAccumulatedSeconds[currentKey] =
          (taskAccumulatedSeconds[currentKey] ?? 0) +
          stopwatch.elapsed.inSeconds;
      stopwatch.stop();
      stopwatch.reset();
      running = false;
    }

    final p = await SharedPreferences.getInstance();
    await p.remove(storageKey);
    if (!mounted) return;

    final sessionsToRecord = <StudySession>[];
    final now = DateTime.now();
    int counter = 0;

    for (final entry in taskAccumulatedSeconds.entries) {
      final sec = entry.value;
      if (sec <= 0) continue;

      final entryTaskId = entry.key.isEmpty ? null : entry.key;
      final isValidTask = entryTaskId == null ||
          widget.tasks.any((t) => t.id == entryTaskId);
      final targetTaskId = isValidTask ? entryTaskId : null;

      counter++;
      sessionsToRecord.add(
        StudySession(
          id: '${now.microsecondsSinceEpoch}_${widget.exam.id}_$counter',
          examId: widget.exam.id,
          taskId: targetTaskId,
          endedAt: now,
          seconds: sec,
        ),
      );
    }

    Navigator.pop(context, sessionsToRecord);
  }

  Future<void> confirmExit() async {
    if (totalSessionSeconds == 0) {
      Navigator.pop(context, <StudySession>[]);
      return;
    }
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('공부 종료'),
        content: const Text('현재 공부 시간을 기록하고 돌아갈까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('계속 공부'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('기록하고 종료'),
          ),
        ],
      ),
    );
    if (result == true) await finish();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker?.cancel();
    stopwatch.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curSec = seconds;
    final h = curSec ~/ 3600;
    final m = (curSec % 3600) ~/ 60;
    final sec = curSec % 60;
    final clock = [
      h,
      m,
      sec,
    ].map((n) => n.toString().padLeft(2, '0')).join(':');
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) confirmExit();
      },
      child: Scaffold(
        appBar: AppBar(title: Text('${widget.exam.subject} 공부 타이머')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '공부할 항목 선택 (선택 사항)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Builder(
                      builder: (context) {
                        final seenIds = <String>{''};
                        final dropdownItems = <DropdownMenuItem<String>>[
                          const DropdownMenuItem(value: '', child: Text('자유 공부')),
                        ];
                        for (final t in widget.tasks) {
                          if (t.id.isNotEmpty && seenIds.add(t.id)) {
                            dropdownItems.add(
                              DropdownMenuItem(
                                value: t.id,
                                child: Text(
                                  t.title,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            );
                          }
                        }

                        final safeValue =
                            (taskId != null && seenIds.contains(taskId))
                                ? taskId!
                                : '';

                        return DropdownButtonFormField<String>(
                          value: safeValue,
                          isExpanded: true,
                          items: dropdownItems,
                          onChanged: (v) {
                            final newTaskId =
                                (v == null || v.isEmpty) ? null : v;
                            switchTask(newTaskId);
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 36),
                    Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          clock,
                          style: const TextStyle(
                            fontSize: 54,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF263653),
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        running ? '공부 중' : '일시정지',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ),
                    const SizedBox(height: 35),
                    FilledButton.icon(
                      onPressed: ready ? toggleTimer : null,
                      icon: Icon(running ? Icons.pause : Icons.play_arrow),
                      label: Text(
                        running
                            ? '일시정지'
                            : curSec > 0
                            ? '다시 시작'
                            : '시작',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: blue,
                        padding: const EdgeInsets.all(18),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: ready ? finish : null,
                      child: const Text('공부 종료 및 기록 저장'),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      '타이머는 앱을 벗어나면 일시정지하며, 마지막 저장된 시간부터 복원할 수 있어요.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
