import 'package:flutter/material.dart';
import 'exam_form_page.dart';

/// AI 맞춤형 학습 추천 대상 시험 과목 선택 다이얼로그
/// - 등록된 시험이 2개 이상일 때 표시
/// - 과목명, 목표 학점, 시험 D-day, 등록된 단원 수 표시
/// - 라디오 버튼 및 선택형 카드 방식으로 단일 과목 선택
/// - 과목 선택 전에는 'AI 추천받기' 버튼 비활성화
/// - '닫기' 및 'AI 추천받기' 액션 제공
class ExamSelectionDialog extends StatefulWidget {
  final List<ExamInfo> exams;
  final String? initialSelectedExamId;

  const ExamSelectionDialog({
    super.key,
    required this.exams,
    this.initialSelectedExamId,
  });

  @override
  State<ExamSelectionDialog> createState() => _ExamSelectionDialogState();
}

class _ExamSelectionDialogState extends State<ExamSelectionDialog> {
  static const blue = Color(0xFF5278D9);
  static const navy = Color(0xFF263653);

  String? _selectedExamId;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    // 과목 선택 전 버튼 비활성화를 위해 기본값은 null로 시작하되,
    // 명시적으로 initialSelectedExamId가 전달된 경우에만 설정
    _selectedExamId = widget.initialSelectedExamId;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _formatDDay(DateTime date) {
    final now = DateTime.now();
    final d =
        DateUtils.dateOnly(date).difference(DateUtils.dateOnly(now)).inDays;
    if (d == 0) return 'D-DAY';
    if (d > 0) return 'D-$d';
    return 'D+${-d}';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 620),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. 상단 헤더
            Container(
              padding: const EdgeInsets.fromLTRB(22, 18, 14, 16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFFE8EDF5))),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDF1FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.auto_awesome, color: blue, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI 추천 대상 과목 선택',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: navy,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '맞춤형 학습 추천을 받을 시험 과목을 선택해 주세요.',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    tooltip: '닫기',
                    onPressed: () => Navigator.pop(context, null),
                  ),
                ],
              ),
            ),

            // 2. 시험 과목 선택 목록 영역 (스크롤바 연동 및 Overflow 방지)
            Flexible(
              child: Scrollbar(
                controller: _scrollController,
                thumbVisibility: true,
                trackVisibility: true,
                interactive: true,
                thickness: 8,
                radius: const Radius.circular(4),
                child: ListView.separated(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 18, 22, 18),
                  shrinkWrap: true,
                  itemCount: widget.exams.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final exam = widget.exams[index];
                    final isSelected = _selectedExamId == exam.id;
                    final ddayText = _formatDDay(exam.examDate);
                    final isDDay = ddayText == 'D-DAY';

                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        setState(() {
                          _selectedExamId = exam.id;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFFF2F6FF)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected ? blue : const Color(0xFFE8EDF5),
                            width: isSelected ? 2 : 1,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: blue.withValues(alpha: 0.12),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          children: [
                            Radio<String>(
                              value: exam.id,
                              groupValue: _selectedExamId,
                              activeColor: blue,
                              onChanged: (val) {
                                setState(() {
                                  _selectedExamId = val;
                                });
                              },
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          exam.subject,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: navy,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? const Color(0xFFE0EBFF)
                                              : const Color(0xFFEDF1FF),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '목표 ${exam.grade}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: blue,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        ddayText,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: isDDay
                                              ? const Color(0xFFE05252)
                                              : const Color(0xFF4A5568),
                                        ),
                                      ),
                                      const Text(
                                        '·',
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        '단원 ${exam.chapters.length}개',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF6B7A99),
                                        ),
                                      ),
                                      const Text(
                                        '·',
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        '하루 ${exam.dailyStudyMinutes}분',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF6B7A99),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // 3. 하단 액션 바
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: Color(0xFFF9FAFD),
                border: Border(top: BorderSide(color: Color(0xFFE8EDF5))),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, null),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: navy,
                        side: const BorderSide(color: Color(0xFFD0D7E2)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('닫기'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _selectedExamId == null
                          ? null
                          : () {
                              final selected = widget.exams.firstWhere(
                                (e) => e.id == _selectedExamId,
                              );
                              Navigator.pop(context, selected);
                            },
                      icon: const Icon(Icons.auto_awesome, size: 16),
                      label: const Text('AI 추천받기'),
                      style: FilledButton.styleFrom(
                        backgroundColor: blue,
                        disabledBackgroundColor: const Color(0xFFBAC7E8),
                        disabledForegroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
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
    );
  }
}
