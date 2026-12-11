import 'dart:async';

import 'package:flutter/material.dart';

// ==================================================
// 1. 앱 실행
// ==================================================

void main() {
  runApp(const MyApp());
}

// ==================================================
// 2. 과목 데이터 모델
// ==================================================

class Subject {
  final String id;
  final String name;

  const Subject({required this.id, required this.name});
}

enum ScheduleType { exam, assignment }

class Schedule {
  final String id;
  final String subjectId;
  final String title;
  final ScheduleType type;
  final DateTime dueDate;
  final bool isCompleted;

  const Schedule({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.type,
    required this.dueDate,
    this.isCompleted = false,
  });
}

// ==================================================
// 3. StepUp 디자인 색상
// ==================================================

const Color kBackground = Color(0xFFF0FAF6);
const Color kMintLight = Color(0xFFD5F2E6);
const Color kPrimary = Color(0xFF287E66);
const Color kTextPrimary = Color(0xFF203D34);
const Color kTextSecondary = Color(0xFF647970);
const Color kBorder = Color(0xFFDCEAE4);

// ==================================================
// 4. 앱 전체 설정
// ==================================================

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StepUp',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        useMaterial3: true,

        colorScheme: ColorScheme.fromSeed(
          seedColor: kPrimary,
          brightness: Brightness.light,
          primary: kPrimary,
          surface: Colors.white,
        ),

        scaffoldBackgroundColor: kBackground,

        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: kTextPrimary,
          elevation: 0,
          centerTitle: false,
          surfaceTintColor: Colors.transparent,
        ),

        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: kMintLight,
          elevation: 0,
          height: 76,
        ),

        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,

          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),

          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kBorder),
          ),

          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kBorder),
          ),

          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kPrimary, width: 1.5),
          ),
        ),

        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: kPrimary,
            foregroundColor: Colors.white,
            minimumSize: const Size(100, 52),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),

      home: const StepUpPage(),
    );
  }
}

// ==================================================
// 5. 공통 상위 StatefulWidget
// ==================================================

class StepUpPage extends StatefulWidget {
  const StepUpPage({super.key});

  @override
  State<StepUpPage> createState() => _StepUpPageState();
}

class _StepUpPageState extends State<StepUpPage> {
  // 모든 화면에서 공유하는 과목 목록
  final List<Subject> _subjects = [];

  // 메모리 기반 과목 ID 순번
  int _nextSubjectId = 1;

  // 최초 실행 화면: 홈
  int _selectedIndex = 0;

  // 일정과 공부 화면의 독립적인 과목 선택 상태
  String? _selectedScheduleSubjectId;
  String? _selectedStudySubjectId;

  // 과목명 입력 관리
  final TextEditingController _subjectController = TextEditingController();

  // 입력 오류 메시지
  String? _errorMessage;

  final List<Schedule> _schedules = [];
  int _nextScheduleId = 1;
  final TextEditingController _scheduleTitleController =
      TextEditingController();
  ScheduleType? _selectedScheduleType;
  DateTime? _selectedDueDate;
  String? _scheduleErrorMessage;

  // 공부 타이머 상태
  Timer? _studyTimer;
  bool _isStudying = false;
  bool _hasStoppedStudy = false;
  int _elapsedSeconds = 0;
  String? _studyErrorMessage;

  // ==================================================
  // 6. 컨트롤러 자원 정리
  // ==================================================

  @override
  void dispose() {
    _studyTimer?.cancel();
    _subjectController.dispose();
    _scheduleTitleController.dispose();
    super.dispose();
  }

  // ==================================================
  // 7. 과목 등록 및 입력값 검증
  // ==================================================

  void _registerSubject() {
    // 앞뒤 공백 제거
    final String name = _subjectController.text.trim();

    // 빈 값 및 공백 입력 검사
    if (name.isEmpty) {
      setState(() {
        _errorMessage = '과목명을 입력해 주세요.';
      });

      return;
    }

    // 동일 문자열 기준 중복 검사
    final bool isDuplicate = _subjects.any((subject) => subject.name == name);

    if (isDuplicate) {
      setState(() {
        _errorMessage = '이미 등록된 과목입니다.';
      });

      return;
    }

    // 검증을 통과한 경우에만 데이터 변경
    setState(() {
      _subjects.add(Subject(id: _nextSubjectId.toString(), name: name));

      _nextSubjectId++;
      _errorMessage = null;
      _subjectController.clear();
    });
  }

  // ==================================================
  // 8. 화면 이동
  // ==================================================

  void _changePage(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _buildCurrentPage() {
    switch (_selectedIndex) {
      case 0:
        return _buildHomePage();

      case 1:
        return _buildSchedulePage();

      case 2:
        return _buildStudyPage();

      case 3:
        return _buildMyPage();

      default:
        return _buildHomePage();
    }
  }

  // ==================================================
  // 9. 공통 화면 구성 위젯
  // ==================================================

  // Windows 창 크기 변경에 대응하는 공통 레이아웃
  Widget _buildPageLayout({required List<Widget> children}) {
    return SafeArea(
      top: false,
      bottom: false,

      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }

  // 화면 제목 및 설명
  Widget _buildPageHeader({
    required String title,
    required String subtitle,
    Key? titleKey,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          title,
          key: titleKey,

          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.bold,
            color: kTextPrimary,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          subtitle,

          style: const TextStyle(fontSize: 15, color: kTextSecondary),
        ),
      ],
    );
  }

  // 공통 흰색 카드
  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: kBorder),

        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),

      child: child,
    );
  }

  // 공통 아이콘 배경
  Widget _buildIconBox(IconData icon) {
    return Container(
      width: 48,
      height: 48,

      decoration: BoxDecoration(
        color: kMintLight,
        borderRadius: BorderRadius.circular(14),
      ),

      child: Icon(icon, color: kPrimary, size: 25),
    );
  }

  // 공통 빈 상태 안내
  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    String? description,
    Key? messageKey,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 24),

      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,

        children: [
          Icon(icon, size: 42, color: kPrimary),

          const SizedBox(height: 14),

          Text(
            title,
            key: messageKey,
            textAlign: TextAlign.center,

            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: kTextPrimary,
            ),
          ),

          if (description != null) ...[
            const SizedBox(height: 8),

            Text(
              description,
              textAlign: TextAlign.center,

              style: const TextStyle(
                fontSize: 13,
                color: kTextSecondary,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // 홈 화면의 정보 카드
  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String message,
    required Key messageKey,
  }) {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          _buildIconBox(icon),

          const SizedBox(height: 18),

          Text(
            title,

            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: kTextPrimary,
            ),
          ),

          const SizedBox(height: 14),

          Text(
            message,
            key: messageKey,

            style: const TextStyle(
              fontSize: 14,
              color: kTextSecondary,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 10),
        ],
      ),
    );
  }

  // ==================================================
  // 10. 홈 화면
  // FR01, FR02, FR11
  // ==================================================

  Widget _buildHomePage() {
    return _buildPageLayout(
      children: [
        _buildPageHeader(
          title: 'StepUp',
          subtitle: '대학생 맞춤형 통합 학습 관리',
          titleKey: const Key('homePageTitle'),
        ),

        const SizedBox(height: 28),

        // 넓은 창에서는 가로 배치,
        // 좁은 창에서는 세로 배치
        LayoutBuilder(
          builder: (context, constraints) {
            final Widget studyCard = _buildInfoCard(
              icon: Icons.menu_book_rounded,
              title: '오늘의 학습 현황',
              message: '아직 학습 기록이 없습니다.',
              messageKey: const Key('homeStudyEmpty'),
            );

            final Widget scheduleCard = _buildInfoCard(
              icon: Icons.calendar_month_rounded,
              title: '다가오는 일정',
              message: _schedules.isEmpty
                  ? '등록된 일정이 없습니다.'
                  : _schedules.any(
                      (s) => !s.dueDate.isBefore(
                        DateUtils.dateOnly(DateTime.now()),
                      ),
                    )
                  ? '다가오는 일정이 있습니다. 일정 화면에서 확인하세요.'
                  : '다가오는 일정이 없습니다.',
              messageKey: Key(
                _schedules.isEmpty ? 'homeScheduleEmpty' : 'homeScheduleStatus',
              ),
            );

            if (constraints.maxWidth >= 650) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Expanded(child: studyCard),
                  const SizedBox(width: 16),
                  Expanded(child: scheduleCard),
                ],
              );
            }

            return Column(
              children: [studyCard, const SizedBox(height: 16), scheduleCard],
            );
          },
        ),

        const SizedBox(height: 20),

        Container(
          padding: const EdgeInsets.all(24),

          decoration: BoxDecoration(
            color: kMintLight,
            borderRadius: BorderRadius.circular(22),
          ),

          child: Column(
            children: [
              const Icon(Icons.auto_stories_rounded, color: kPrimary, size: 42),

              const SizedBox(height: 14),

              Text(
                _subjects.isEmpty
                    ? '나만의 학습 관리를 시작해 보세요!'
                    : '학습 관리를 시작할 준비가 되었어요!',

                textAlign: TextAlign.center,

                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: kTextPrimary,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                _subjects.isEmpty
                    ? '마이 화면에서 과목을 등록하세요.'
                    : '등록된 과목을 일정과 공부 화면에서 선택하세요.',

                key: const Key('homeSubjectGuide'),
                textAlign: TextAlign.center,

                style: const TextStyle(
                  fontSize: 14,
                  color: kTextSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==================================================
  // 11. 공통 과목 선택 위젯
  // FR09, FR10, FR11
  // ==================================================

  Widget _buildSubjectSelector({
    required Key selectorKey,
    required String? selectedId,
    required ValueChanged<String?> onChanged,
  }) {
    final bool hasSubjects = _subjects.isNotEmpty;

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            '과목 선택',

            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: kTextPrimary,
            ),
          ),

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),

            decoration: BoxDecoration(
              color: hasSubjects ? Colors.white : const Color(0xFFF4F7F5),

              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kBorder),
            ),

            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                key: selectorKey,

                value: hasSubjects ? selectedId : null,

                isExpanded: true,
                menuMaxHeight: 320,
                borderRadius: BorderRadius.circular(14),

                icon: const Icon(Icons.keyboard_arrow_down_rounded),

                hint: const Text('과목을 선택하세요.', overflow: TextOverflow.ellipsis),

                disabledHint: const Text(
                  '등록된 과목이 없습니다.',
                  overflow: TextOverflow.ellipsis,
                ),

                items: _subjects.map((subject) {
                  return DropdownMenuItem<String>(
                    value: subject.id,

                    child: Text(
                      subject.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),

                // 과목이 없으면 선택 비활성화
                onChanged: hasSubjects ? onChanged : null,
              ),
            ),
          ),

          if (!hasSubjects) ...[
            const SizedBox(height: 12),

            const Text(
              '마이 화면에서 먼저 과목을 등록해 주세요.',

              style: TextStyle(
                fontSize: 13,
                color: kTextSecondary,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==================================================
  // 12. 일정 화면
  // FR09, FR11, FR12
  // ==================================================

  String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Future<void> _pickDueDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDueDate ?? today,
      switchToInputEntryModeIcon: const Icon(Icons.edit_outlined),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
    );
    if (!mounted || picked == null) return;
    setState(() => _selectedDueDate = DateUtils.dateOnly(picked));
  }

  void _registerSchedule() {
    final subjectId = _selectedScheduleSubjectId;
    final title = _scheduleTitleController.text.trim();
    final type = _selectedScheduleType;
    final date = _selectedDueDate;
    String? error;
    if (subjectId == null || !_subjects.any((s) => s.id == subjectId)) {
      error = '과목을 선택해 주세요.';
    } else if (type == null) {
      error = '일정 유형을 선택해 주세요.';
    } else if (title.isEmpty) {
      error = '일정명을 입력해 주세요.';
    } else if (date == null) {
      error = '날짜를 선택해 주세요.';
    } else if (_schedules.any(
      (s) =>
          s.subjectId == subjectId &&
          s.type == type &&
          s.title == title &&
          DateUtils.isSameDay(s.dueDate, date),
    )) {
      error = '이미 등록된 일정입니다.';
    }
    if (error != null) {
      setState(() => _scheduleErrorMessage = error);
      return;
    }
    setState(() {
      _schedules.add(
        Schedule(
          id: _nextScheduleId.toString(),
          subjectId: subjectId!,
          title: title,
          type: type!,
          dueDate: date!,
        ),
      );
      _nextScheduleId++;
      _scheduleTitleController.clear();
      _selectedScheduleType = null;
      _selectedDueDate = null;
      _scheduleErrorMessage = null;
    });
  }

  Widget _buildScheduleForm() {
    final enabled = _subjects.isNotEmpty;
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '일정 등록',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          const Text('일정 유형'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              for (final type in ScheduleType.values)
                ChoiceChip(
                  key: Key(
                    type == ScheduleType.exam
                        ? 'scheduleExam'
                        : 'scheduleAssignment',
                  ),
                  label: Text(type == ScheduleType.exam ? '시험' : '과제'),
                  selected: _selectedScheduleType == type,
                  onSelected: enabled
                      ? (_) => setState(() => _selectedScheduleType = type)
                      : null,
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('scheduleTitleField'),
            controller: _scheduleTitleController,
            enabled: enabled,
            decoration: const InputDecoration(labelText: '일정명'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('scheduleDateButton'),
            onPressed: enabled ? _pickDueDate : null,
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(
              _selectedDueDate == null
                  ? '날짜 선택'
                  : _formatDate(_selectedDueDate!),
            ),
          ),
          if (_scheduleErrorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _scheduleErrorMessage!,
              key: const Key('scheduleError'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('registerScheduleButton'),
            onPressed: enabled ? _registerSchedule : null,
            child: const Text('일정 등록'),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleList() {
    final visible =
        _schedules
            .where((s) => s.subjectId == _selectedScheduleSubjectId)
            .toList()
          ..sort((a, b) {
            final result = a.dueDate.compareTo(b.dueDate);
            return result != 0
                ? result
                : int.parse(a.id).compareTo(int.parse(b.id));
          });
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  '등록된 일정',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
              ),
              Text('${visible.length}개', key: const Key('scheduleCount')),
            ],
          ),
          const SizedBox(height: 12),
          if (visible.isEmpty)
            _buildEmptyState(
              icon: Icons.calendar_month_rounded,
              title: _selectedScheduleSubjectId == null
                  ? '과목을 선택해 주세요.'
                  : '등록된 일정이 없습니다.',
            )
          else
            for (final schedule in visible)
              Container(
                key: ValueKey<String>('schedule-${schedule.id}'),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: kBackground,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    _buildIconBox(
                      schedule.type == ScheduleType.exam
                          ? Icons.assignment_outlined
                          : Icons.task_alt,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_subjects.firstWhere((s) => s.id == schedule.subjectId).name} · ${schedule.type == ScheduleType.exam ? '시험' : '과제'}',
                            style: const TextStyle(color: kTextSecondary),
                          ),
                          Text(
                            schedule.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(_formatDate(schedule.dueDate)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildSchedulePage() {
    return _buildPageLayout(
      children: [
        _buildPageHeader(
          title: '학습 일정',
          subtitle: '시험과 과제 일정을 관리하세요.',
          titleKey: const Key('schedulePageTitle'),
        ),
        const SizedBox(height: 28),
        _buildSubjectSelector(
          selectorKey: const Key('scheduleSubjectDropdown'),
          selectedId: _selectedScheduleSubjectId,
          onChanged: (value) =>
              setState(() => _selectedScheduleSubjectId = value),
        ),
        const SizedBox(height: 20),
        _buildScheduleForm(),
        const SizedBox(height: 20),
        _buildScheduleList(),
      ],
    );
  }

  // ==================================================
  // 13. 공부 화면
  // FR10, FR11, FR12, M04
  // ==================================================

  String _formatElapsed(int totalSeconds) {
    final int hours = totalSeconds ~/ 3600;
    final int minutes = (totalSeconds % 3600) ~/ 60;
    final int seconds = totalSeconds % 60;
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  void _startStudyTimer() {
    if (_isStudying) {
      return;
    }

    final String? subjectId = _selectedStudySubjectId;
    if (subjectId == null || !_subjects.any((s) => s.id == subjectId)) {
      setState(() {
        _studyErrorMessage = '과목을 선택해 주세요.';
      });
      return;
    }

    _studyTimer?.cancel();
    setState(() {
      _isStudying = true;
      _hasStoppedStudy = false;
      _elapsedSeconds = 0;
      _studyErrorMessage = null;
    });

    _studyTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _elapsedSeconds++;
      });
    });
  }

  void _stopStudyTimer() {
    if (!_isStudying) {
      return;
    }

    _studyTimer?.cancel();
    _studyTimer = null;
    setState(() {
      _isStudying = false;
      _hasStoppedStudy = true;
    });
  }

  Widget _buildStudyTimerCard() {
    final bool hasSubjects = _subjects.isNotEmpty;
    final String statusText = _isStudying
        ? '공부 중'
        : _hasStoppedStudy
        ? '공부 종료'
        : '대기 중';

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _buildIconBox(Icons.timer_outlined),
              const SizedBox(width: 14),
              const Expanded(
                child: Text(
                  '공부 타이머',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: kTextPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _isStudying ? kMintLight : kBackground,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusText,
                  key: const Key('studyTimerStatus'),
                  style: TextStyle(
                    color: _isStudying ? kPrimary : kTextSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            decoration: BoxDecoration(
              color: kBackground,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: kBorder),
            ),
            child: Column(
              children: [
                Text(
                  _formatElapsed(_elapsedSeconds),
                  key: const Key('studyTimerDisplay'),
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: kTextPrimary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  '경과 시간',
                  style: TextStyle(fontSize: 13, color: kTextSecondary),
                ),
              ],
            ),
          ),
          if (_studyErrorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _studyErrorMessage!,
              key: const Key('studyError'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  key: const Key('startTimerButton'),
                  onPressed: (hasSubjects && !_isStudying)
                      ? _startStudyTimer
                      : null,
                  child: const Text(
                    '시작',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  key: const Key('stopTimerButton'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(100, 52),
                    side: const BorderSide(color: kBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isStudying ? _stopStudyTimer : null,
                  child: const Text(
                    '종료',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStudyPage() {
    return _buildPageLayout(
      children: [
        _buildPageHeader(
          title: '공부',
          subtitle: '공부할 과목을 선택하세요.',
          titleKey: const Key('studyPageTitle'),
        ),

        const SizedBox(height: 28),

        _buildSubjectSelector(
          selectorKey: const Key('studySubjectDropdown'),

          selectedId: _selectedStudySubjectId,

          onChanged: (value) {
            if (_isStudying) {
              return;
            }
            setState(() {
              _selectedStudySubjectId = value;
              _studyErrorMessage = null;
            });
          },
        ),

        const SizedBox(height: 20),

        _buildStudyTimerCard(),
      ],
    );
  }

  // ==================================================
  // 14. 과목 입력창
  // FR04~FR08
  // ==================================================

  Widget _buildSubjectInput() {
    return TextField(
      key: const Key('subjectNameField'),

      controller: _subjectController,
      textInputAction: TextInputAction.done,

      decoration: InputDecoration(
        hintText: '과목명을 입력하세요.',
        prefixIcon: const Icon(Icons.menu_book_outlined),
        errorText: _errorMessage,
        errorMaxLines: 2,
      ),

      onSubmitted: (_) {
        _registerSubject();
      },
    );
  }

  Widget _buildRegisterButton() {
    return FilledButton(
      key: const Key('registerSubjectButton'),

      onPressed: _registerSubject,

      child: const Text('등록', style: TextStyle(fontWeight: FontWeight.w600)),
    );
  }

  // ==================================================
  // 15. 마이 화면
  // FR04~FR08, FR11, FR12
  // ==================================================

  Widget _buildMyPage() {
    return _buildPageLayout(
      children: [
        _buildPageHeader(
          title: '마이',
          subtitle: '나의 학습 과목을 관리하세요.',
          titleKey: const Key('myPageTitle'),
        ),

        const SizedBox(height: 28),

        // 과목 등록 카드
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              const Text(
                '과목 관리',

                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: kTextPrimary,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                '학습할 과목을 등록해 주세요.',

                style: TextStyle(fontSize: 14, color: kTextSecondary),
              ),

              const SizedBox(height: 18),

              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 480) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        Expanded(child: _buildSubjectInput()),

                        const SizedBox(width: 12),

                        _buildRegisterButton(),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,

                    children: [
                      _buildSubjectInput(),
                      const SizedBox(height: 12),
                      _buildRegisterButton(),
                    ],
                  );
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // 등록된 과목 목록 카드
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '등록된 과목',

                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: kTextPrimary,
                      ),
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),

                    decoration: BoxDecoration(
                      color: kMintLight,
                      borderRadius: BorderRadius.circular(20),
                    ),

                    child: Text(
                      '${_subjects.length}개',
                      key: const Key('subjectCount'),

                      style: const TextStyle(
                        color: kPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              if (_subjects.isEmpty)
                _buildEmptyState(
                  icon: Icons.library_books_outlined,
                  title: '아직 등록된 과목이 없습니다.',
                  description: '위 입력창에서 첫 과목을 등록해 보세요.',
                  messageKey: const Key('mySubjectEmpty'),
                )
              else
                Column(
                  key: const Key('registeredSubjectList'),

                  children: _subjects.map((subject) {
                    return Container(
                      key: ValueKey<String>('subject-${subject.id}'),

                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),

                      decoration: BoxDecoration(
                        color: kBackground,
                        borderRadius: BorderRadius.circular(14),
                      ),

                      child: Row(
                        children: [
                          _buildIconBox(Icons.menu_book_rounded),

                          const SizedBox(width: 14),

                          // 긴 과목명으로 인한 가로 넘침 방지
                          Expanded(
                            child: Text(
                              subject.name,
                              softWrap: true,

                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: kTextPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // ==================================================
  // 16. 전체 화면 및 공통 하단 메뉴
  // FR01, FR02, FR03, FR12, FR13
  // ==================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.school_rounded, color: kPrimary, size: 28),

            SizedBox(width: 10),

            Text(
              'StepUp',

              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            ),
          ],
        ),
      ),

      body: _buildCurrentPage(),

      bottomNavigationBar: NavigationBar(
        key: const Key('mainNavigationBar'),

        selectedIndex: _selectedIndex,

        onDestinationSelected: _changePage,

        destinations: const [
          NavigationDestination(
            key: Key('navHome'),
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: '홈',
          ),

          NavigationDestination(
            key: Key('navSchedule'),
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: '일정',
          ),

          NavigationDestination(
            key: Key('navStudy'),
            icon: Icon(Icons.timer_outlined),
            selectedIcon: Icon(Icons.timer_rounded),
            label: '공부',
          ),

          NavigationDestination(
            key: Key('navMy'),
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: '마이',
          ),
        ],
      ),
    );
  }
}
