import 'package:flutter/material.dart';
import 'ai_study_recommendation_model.dart';
import 'exam_form_page.dart';
import 'gemini_proxy_service.dart';

/// AI 맞춤형 공부 계획 추천 결과 화면 다이얼로그 (방안 A: 단일 다이얼로그 내 상태 전환)
/// - 내부에서 로딩, 성공, 에러 상태를 자체 관리하여 Navigator.pop() 타이밍 문제로 인한 홈 화면 백화 현상을 원천 방지
/// - PC 및 모바일(iPhone Safari 375~430px) 반응형 지원
class AiStudyRecommendationDialog extends StatefulWidget {
  final ExamInfo exam;
  final int daysLeft;
  final GeminiProxyService proxyService;
  final String prompt;
  final List<String> existingTaskTitles;

  // 단위 테스트 및 기 생성된 추천 객체가 있는 경우를 위한 선택적 파라미터
  final AiStudyRecommendation? initialRecommendation;
  final String? initialErrorMessage;

  const AiStudyRecommendationDialog({
    super.key,
    required this.exam,
    required this.daysLeft,
    required this.proxyService,
    required this.prompt,
    required this.existingTaskTitles,
    this.initialRecommendation,
    this.initialErrorMessage,
  });

  @override
  State<AiStudyRecommendationDialog> createState() =>
      _AiStudyRecommendationDialogState();
}

class _AiStudyRecommendationDialogState
    extends State<AiStudyRecommendationDialog> {
  static const blue = Color(0xFF5278D9);
  static const navy = Color(0xFF263653);

  bool _isLoading = true;
  bool _isUnauthorized = false;
  String? _errorMessage;
  AiStudyRecommendation? _recommendation;
  List<AiRecommendedTask> _tasks = [];
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialRecommendation != null) {
      _isLoading = false;
      _recommendation = widget.initialRecommendation;
      _tasks = _recommendation!.recommendedTasks;
    } else if (widget.initialErrorMessage != null) {
      _isLoading = false;
      _errorMessage = widget.initialErrorMessage;
    } else {
      _loadAiRecommendation();
    }
  }

  Future<void> _loadAiRecommendation() async {
    setState(() {
      _isLoading = true;
      _isUnauthorized = false;
      _errorMessage = null;
    });

    try {
      final response = await widget.proxyService.ask(prompt: widget.prompt);
      if (!mounted) return;

      AiStudyRecommendation parsed;
      try {
        parsed = AiStudyRecommendation.fromRawAnswer(
          targetExamId: widget.exam.id,
          rawAnswer: response.answer,
          existingTaskTitles: widget.existingTaskTitles,
        );
      } catch (e) {
        // 비정상/파싱 불가 응답인 경우 캐시에서 제거하여 잘못된 응답 반복 반환 방지
        widget.proxyService.removeCache(widget.prompt);
        debugPrint('AI 추천 결과 JSON 파싱 실패: $e');
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = 'AI 추천 결과를 정리하는 중 문제가 발생했습니다.\n다시 시도해 주세요.';
        });
        return;
      }

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _recommendation = parsed;
        _tasks = parsed.recommendedTasks;
      });
    } on GeminiProxyException catch (e) {
      widget.proxyService.removeCache(widget.prompt);
      final isUnauthorized = e.type == GeminiProxyErrorType.unauthorized;
      if (isUnauthorized) {
        final provider = widget.proxyService.tokenProvider;
        if (provider is MemoryTokenProvider) {
          provider.clear();
        }
      }
      debugPrint('GeminiProxyException 발생: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isUnauthorized = isUnauthorized;
        _errorMessage = isUnauthorized
            ? '인증에 실패했습니다(401). 닫은 뒤 AI 추천받기를 다시 눌러 TEST_TOKEN을 새로 입력해 주세요.'
            : e.message;
      });
    } catch (e, st) {
      widget.proxyService.removeCache(widget.prompt);
      debugPrint('AI 추천 처리 중 예상치 못한 오류 발생: $e\n$st');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'AI 추천을 불러오는 중 일시적인 오류가 발생했습니다.\n다시 시도해 주세요.';
      });
    }
  }

  int get _selectedCount => _tasks.where((t) => t.isSelected).length;

  int get _selectedMinutes =>
      _tasks.where((t) => t.isSelected).fold<int>(0, (sum, t) => sum + t.minutes);

  bool get _isAllSelected => _tasks.isNotEmpty && _tasks.every((t) => t.isSelected);

  void _toggleSelectAll(bool? value) {
    final select = value ?? false;
    setState(() {
      for (final t in _tasks) {
        t.isSelected = select;
      }
    });
  }

  String _formatDDay(int days) {
    if (days == 0) return 'D-DAY';
    if (days > 0) return 'D-$days';
    return 'D+${-days}';
  }

  @override
  Widget build(BuildContext context) {
    final bool isExceeded = _selectedMinutes > widget.exam.dailyStudyMinutes;

    return PopScope(
      canPop: !_isLoading, // 로딩 중에는 바깥 클릭 및 ESC 키로 인한 조기 종료 방지
      child: Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680, maxHeight: 720),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. 공통 상단 헤더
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
                            'AI 맞춤형 공부 계획 추천',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: navy,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            '시험 정보와 단원별 이해도를 분석한 실천 가이드',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.grey),
                      tooltip: '닫기',
                      onPressed: _isLoading ? null : () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              // 2. 본문 영역: 상태별 (로딩 / 에러 / 성공 결과) 렌더링
              if (_isLoading)
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 50,
                            height: 50,
                            child: CircularProgressIndicator(strokeWidth: 3, color: blue),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'AI가 맞춤형 공부 방법을 분석하고 있어요...',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: navy,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${widget.exam.subject} 시험의 목표 학점(${widget.exam.grade})과 단원별 이해도를 분석하는 중입니다.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (_errorMessage != null)
                Flexible(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1F0),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFFFA39E)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.error_outline,
                                color: Color(0xFFCF1322),
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    '추천 결과를 불러오지 못했습니다',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: Color(0xFFA8071A),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _errorMessage!,
                                    style: const TextStyle(
                                      color: Color(0xFF5A6B87),
                                      fontSize: 13,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else
                // 3. 성공 결과 뷰
                Flexible(
                  child: Scrollbar(
                    controller: _scrollController,
                    thumbVisibility: true,
                    trackVisibility: true,
                    interactive: true,
                    thickness: 8,
                    radius: const Radius.circular(4),
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 16, 24, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 스크롤 안내 배너
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0F4FC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFD6E2FA),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.touch_app_outlined,
                                  size: 16,
                                  color: blue,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '아래로 스크롤하여 원하는 공부 항목을 선택하세요',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF38529A),
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.arrow_downward,
                                  size: 15,
                                  color: blue,
                                ),
                              ],
                            ),
                          ),

                          // 시험 요약 칩
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF6F8FC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE8EDF5)),
                          ),
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                widget.exam.subject,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: navy,
                                ),
                              ),
                              Text(
                                '목표 ${widget.exam.grade}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: blue,
                                ),
                              ),
                              Text(
                                _formatDDay(widget.daysLeft),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFE05252),
                                ),
                              ),
                              Text(
                                '하루 가능 시간: ${widget.exam.dailyStudyMinutes}분',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF5A6B87),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // 종합 학습 전략 카드
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFF2F6FF), Color(0xFFEBF1FF)],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFCDDCF8)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.lightbulb_outline, color: blue, size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'AI 종합 학습 전략',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: navy,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _recommendation!.generalStrategy,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.55,
                                  color: Color(0xFF263653),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // 단원별 공략 팁 (있는 경우)
                        if (_recommendation!.chapterTips.isNotEmpty) ...[
                          const Text(
                            '단원별 맞춤 공략 팁',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: navy,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ..._recommendation!.chapterTips.map((tip) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFFE8EDF5)),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(top: 2),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEDF1FF),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      tip.chapterName.isEmpty ? '공통' : tip.chapterName,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: blue,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      tip.tip,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF4A5568),
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          const SizedBox(height: 12),
                        ],

                        // 추천 공부 항목 헤더 및 전체 선택 바
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              const Text(
                                '실천 가능한 추천 공부 항목',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: navy,
                                ),
                              ),
                              InkWell(
                                borderRadius: BorderRadius.circular(6),
                                onTap: () => _toggleSelectAll(!_isAllSelected),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Checkbox(
                                        value: _isAllSelected,
                                        activeColor: blue,
                                        materialTapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        visualDensity: VisualDensity.compact,
                                        onChanged: _toggleSelectAll,
                                      ),
                                      Text(
                                        _isAllSelected ? '전체 해제' : '전체 선택',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: blue,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),

                        // 추천 항목 카드 리스트
                        ..._tasks.map((task) {
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            color: task.isSelected ? const Color(0xFFF7F9FF) : Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: task.isSelected ? const Color(0xFFCDDCF8) : const Color(0xFFE8EDF5),
                              ),
                            ),
                            elevation: 0,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                setState(() {
                                  task.isSelected = !task.isSelected;
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Checkbox(
                                      value: task.isSelected,
                                      activeColor: blue,
                                      onChanged: (val) {
                                        setState(() {
                                          task.isSelected = val ?? false;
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
                                                  task.title,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.bold,
                                                    color: task.isSelected ? navy : Colors.grey[700],
                                                  ),
                                                ),
                                              ),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFE9EEFF),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  '${task.minutes}분',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: blue,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (task.chapterName.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              '단원: ${task.chapterName}',
                                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                                            ),
                                          ],
                                          const SizedBox(height: 6),
                                          Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                '추천 이유: ',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xFF718096),
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  task.reason,
                                                  style: const TextStyle(fontSize: 11, color: Color(0xFF718096)),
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
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ),

              // 4. 하단 액션 바 (에러/로딩 시에는 간단 닫기, 성공 시 선택 추가 바)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: const BoxDecoration(
                  color: Color(0xFFF9FAFD),
                  border: Border(top: BorderSide(color: Color(0xFFE8EDF5))),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
                ),
                child: _isLoading
                    ? const SizedBox(height: 18)
                    : _errorMessage != null
                        ? Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => Navigator.pop(context),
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
                                  onPressed: _isUnauthorized
                                      ? () => Navigator.pop(context)
                                      : _loadAiRecommendation,
                                  icon: Icon(
                                    _isUnauthorized ? Icons.key_outlined : Icons.refresh,
                                    size: 18,
                                  ),
                                  label: Text(_isUnauthorized ? '토큰 다시 입력' : '다시 시도'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: blue,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    Wrap(
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        Text(
                                          '선택 $_selectedCount개 · 총 $_selectedMinutes분',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: navy,
                                          ),
                                        ),
                                        Text(
                                          '(하루 가능: ${widget.exam.dailyStudyMinutes}분)',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (isExceeded)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFF2E8),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(
                                            color: const Color(0xFFFFBB96),
                                          ),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.info_outline,
                                              size: 13,
                                              color: Color(0xFFD4380D),
                                            ),
                                            SizedBox(width: 4),
                                            Text(
                                              '하루 공부 가능 시간 초과',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFFD4380D),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: OutlinedButton(
                                      onPressed: () => Navigator.pop(context),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      child: const Text('닫기'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 7,
                                    child: FilledButton.icon(
                                      onPressed: _selectedCount == 0
                                          ? null
                                          : () {
                                              final selected = _tasks.where((t) => t.isSelected).toList();
                                              Navigator.pop(context, selected);
                                            },
                                      icon: const Icon(Icons.add_task, size: 18),
                                      label: Text(
                                        _selectedCount == 0
                                            ? '항목을 선택해 주세요'
                                            : '선택한 항목 추가하기 ($_selectedCount개)',
                                      ),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: blue,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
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
      ),
    );
  }
}
