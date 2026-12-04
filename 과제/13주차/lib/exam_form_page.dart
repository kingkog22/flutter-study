import 'package:flutter/material.dart';

class ChapterInfo {
  final String name;
  final String level;
  ChapterInfo({required this.name, required this.level});
  Map<String, dynamic> toMap() => {'name': name, 'level': level};
  factory ChapterInfo.fromMap(Map<String, dynamic> m) => ChapterInfo(
    name: m['name'] as String? ?? '',
    level: m['level'] as String? ?? '보통',
  );
}

class ExamInfo {
  final String id;
  final String subject;
  final String grade;
  final DateTime examDate;
  final int dailyStudyMinutes;
  final List<ChapterInfo> chapters;
  ExamInfo({
    required this.id,
    required this.subject,
    required this.grade,
    required this.examDate,
    required this.dailyStudyMinutes,
    required this.chapters,
  });
  Map<String, dynamic> toMap() => {
    'id': id,
    'subject': subject,
    'grade': grade,
    'examDate': examDate.toIso8601String(),
    'dailyStudyMinutes': dailyStudyMinutes,
    'chapters': chapters.map((e) => e.toMap()).toList(),
  };
  factory ExamInfo.fromMap(Map<String, dynamic> m) => ExamInfo(
    id: m['id'] as String? ?? 'legacy',
    subject: m['subject'] as String? ?? '',
    grade: m['grade'] as String? ?? 'A+',
    examDate: DateTime.parse(m['examDate'] as String),
    dailyStudyMinutes: (m['dailyStudyMinutes'] as num?)?.toInt() ?? 120,
    chapters: ((m['chapters'] as List?) ?? [])
        .map((e) => ChapterInfo.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );
}

class ExamFormPage extends StatefulWidget {
  final ExamInfo? initial;
  const ExamFormPage({super.key, this.initial});
  @override
  State<ExamFormPage> createState() => _ExamFormPageState();
}

class _ExamFormPageState extends State<ExamFormPage> {
  final subjectController = TextEditingController();
  final chapterController = TextEditingController();
  final blue = const Color(0xFF5278D9);
  String grade = 'A+';
  DateTime? date;
  int minutes = 120;
  List<ChapterInfo> chapters = [];

  @override
  void initState() {
    super.initState();
    final e = widget.initial;
    if (e != null) {
      subjectController.text = e.subject;
      grade = e.grade;
      date = e.examDate;
      minutes = e.dailyStudyMinutes;
      chapters = List.of(e.chapters);
    }
  }

  @override
  void dispose() {
    subjectController.dispose();
    chapterController.dispose();
    super.dispose();
  }

  void notice(String s) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));

  void addChapter() {
    final name = chapterController.text.trim();
    if (name.isEmpty) return;
    if (chapters.any((e) => e.name == name)) {
      notice('이미 등록된 단원이에요.');
      return;
    }
    setState(() {
      chapters.add(ChapterInfo(name: name, level: '보통'));
      chapterController.clear();
    });
  }

  Future<void> pickDate() async {
    final now = DateUtils.dateOnly(DateTime.now());
    final first = DateTime(2020);
    final last = DateTime(now.year + 5, 12, 31);
    final picked = await showDatePicker(
      context: context,
      locale: const Locale('ko', 'KR'),
      initialDate: date ?? now.add(const Duration(days: 14)),
      firstDate: first,
      lastDate: last,
      helpText: '시험 날짜 선택',
      cancelText: '취소',
      confirmText: '확인',
    );
    if (picked != null) setState(() => date = picked);
  }

  void save() {
    if (subjectController.text.trim().isEmpty) return notice('과목명을 입력해 주세요.');
    if (date == null) return notice('시험 날짜를 선택해 주세요.');
    if (chapters.isEmpty) return notice('시험 범위를 하나 이상 추가해 주세요.');
    Navigator.pop(
      context,
      ExamInfo(
        id:
            widget.initial?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        subject: subjectController.text.trim(),
        grade: grade,
        examDate: date!,
        dailyStudyMinutes: minutes,
        chapters: List.of(chapters),
      ),
    );
  }

  InputDecoration decoration(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFDDE3EF)),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  );

  Widget heading(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Text(
      title,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        color: Color(0xFF263653),
        fontSize: 15,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(widget.initial == null ? '새 시험 등록' : '시험 정보 수정'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                widget.initial == null ? '새로운 시험을 준비해 볼까요?' : '시험 정보를 수정해 볼까요?',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF263653),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '목표 학점과 시험 범위를 입력해 주세요.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 26),
              heading('과목명'),
              TextField(
                controller: subjectController,
                decoration: decoration('예: 플러터'),
              ),
              const SizedBox(height: 22),
              heading('목표 학점'),
              DropdownButtonFormField<String>(
                value: grade,
                decoration: decoration('목표 학점'),
                items: ['A+', 'A0', 'B+', 'B0', 'C+', 'C0']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (s) {
                  if (s != null) setState(() => grade = s);
                },
              ),
              const SizedBox(height: 22),
              heading('시험 날짜'),
              InkWell(
                onTap: pickDate,
                child: Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFDDE3EF)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_month, color: blue),
                      const SizedBox(width: 12),
                      Text(
                        date == null
                            ? '시험 날짜를 선택해 주세요'
                            : '${date!.year}년 ${date!.month}월 ${date!.day}일',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              heading('하루 공부 가능 시간'),
              Text(
                '${minutes ~/ 60}시간 ${minutes % 60}분',
                style: TextStyle(color: blue, fontWeight: FontWeight.bold),
              ),
              Slider(
                value: minutes.toDouble(),
                min: 30,
                max: 480,
                divisions: 15,
                activeColor: blue,
                onChanged: (v) => setState(() => minutes = v.round()),
              ),
              const SizedBox(height: 22),
              heading('시험 범위 단원'),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: chapterController,
                      decoration: decoration('예: 상태 관리'),
                      onSubmitted: (_) => addChapter(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: addChapter,
                    child: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...List.generate(chapters.length, (i) {
                final c = chapters[i];
                return Card(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${i + 1}. ${c.name}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DropdownButton<String>(
                          value: c.level,
                          underline: const SizedBox(),
                          items: ['잘 알고 있음', '보통', '어려움']
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(
                                    s,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (s) {
                            if (s != null) {
                              setState(
                                () => chapters[i] = ChapterInfo(
                                  name: c.name,
                                  level: s,
                                ),
                              );
                            }
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => chapters.removeAt(i)),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 24),
              SizedBox(
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: blue),
                  onPressed: save,
                  child: Text(
                    widget.initial == null ? '시험 등록하기' : '변경 사항 저장하기',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
