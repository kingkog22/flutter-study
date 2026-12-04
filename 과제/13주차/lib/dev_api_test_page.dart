import 'package:flutter/material.dart';
import 'gemini_proxy_service.dart';

/// 개발자 전용 임시 API 테스트 화면
/// - TEST_TOKEN은 메모리(MemoryTokenProvider)에만 보관되며 로컬 저장소나 로그에 남기지 않습니다.
/// - 테스트 검증 후 본 파일 및 main.dart 연결부만 삭제하여 손쉽게 제거 가능합니다.
class DevApiTestPage extends StatefulWidget {
  final GeminiProxyService proxyService;

  const DevApiTestPage({
    super.key,
    required this.proxyService,
  });

  @override
  State<DevApiTestPage> createState() => _DevApiTestPageState();
}

class _DevApiTestPageState extends State<DevApiTestPage> {
  static const blue = Color(0xFF5278D9);
  static const navy = Color(0xFF263653);

  final _tokenController = TextEditingController();
  final _promptController = TextEditingController(
    text: '안녕하세요! StepUp 웹앱에서 보낸 Gemini API 연동 테스트 메시지입니다. 2줄로 간단히 인사와 응원 메시지를 작성해 주세요.',
  );

  bool _obscureToken = true;
  bool _isLoading = false;
  String? _errorMessage;
  int? _errorStatusCode;
  GeminiProxyResponse? _successResponse;

  @override
  void initState() {
    super.initState();
    // 기존에 메모리에 설정된 토큰이 있다면 표시
    final existingToken = widget.proxyService.tokenProvider.getToken();
    if (existingToken != null) {
      _tokenController.text = existingToken;
    }
  }

  @override
  void dispose() {
    _tokenController.dispose();
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _sendTestRequest() async {
    // 중복 요청 방지 및 로딩 상태 확인
    if (_isLoading) return;

    final token = _tokenController.text.trim();
    final prompt = _promptController.text.trim();

    if (token.isEmpty) {
      setState(() {
        _errorMessage = 'TEST_TOKEN을 입력해 주세요.';
        _errorStatusCode = null;
        _successResponse = null;
      });
      return;
    }

    if (prompt.isEmpty) {
      setState(() {
        _errorMessage = '테스트 프롬프트를 입력해 주세요.';
        _errorStatusCode = null;
        _successResponse = null;
      });
      return;
    }

    // 런타임 메모리 토큰 갱신 (영구 저장하지 않음)
    final provider = widget.proxyService.tokenProvider;
    if (provider is MemoryTokenProvider) {
      provider.setToken(token);
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _errorStatusCode = null;
      _successResponse = null;
    });

    try {
      // 명시적인 테스트이므로 캐시 무시하고 forceRefresh = true 로 호출
      final response = await widget.proxyService.ask(
        prompt: prompt,
        forceRefresh: true,
      );

      if (!mounted) return;
      setState(() {
        _successResponse = response;
      });
    } on GeminiProxyException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _errorStatusCode = e.statusCode;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = '예상치 못한 오류가 발생했습니다: $e';
        _errorStatusCode = null;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _clearMemoryToken() {
    final provider = widget.proxyService.tokenProvider;
    if (provider is MemoryTokenProvider) {
      provider.clear();
    }
    _tokenController.clear();
    setState(() {
      _errorMessage = null;
      _successResponse = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('메모리에 보관된 TEST_TOKEN이 삭제되었습니다.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: const Text('Gemini API 연동 검증 (개발자 전용)'),
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: '메모리 토큰 초기화',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: _clearMemoryToken,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7E6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFD591)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.security, color: Color(0xFFD46B08)),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '이 화면은 Cloudflare Workers 중계 서버 통신 검증용 임시 화면입니다. '
                        '입력한 TEST_TOKEN은 오직 앱 메모리에만 임시 보관되며, 로컬 스토리지에 저장되거나 로그에 기록되지 않습니다.',
                        style: TextStyle(fontSize: 13, color: Color(0xFF873800)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Card(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFE8EDF5)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '중계 서버 설정',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        '엔드포인트: ${widget.proxyService.endpoint}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _tokenController,
                        obscureText: _obscureToken,
                        decoration: InputDecoration(
                          labelText: 'TEST_TOKEN (Bearer 토큰)',
                          hintText: 'Workers에서 검증할 토큰을 입력하세요',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureToken
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () =>
                                setState(() => _obscureToken = !_obscureToken),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _promptController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: '테스트 프롬프트',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: _isLoading ? null : _sendTestRequest,
                          icon: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded),
                          label: Text(_isLoading ? 'AI 응답 요청 중...' : 'Gemini에 테스트 전송'),
                          style: FilledButton.styleFrom(
                            backgroundColor: blue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1F0),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFA39E)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.error_outline, color: Color(0xFFCF1322)),
                          const SizedBox(width: 8),
                          Text(
                            _errorStatusCode != null
                                ? '통신 오류 (HTTP $_errorStatusCode)'
                                : '오류 발생',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFCF1322),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        _errorMessage!,
                        style: const TextStyle(color: Color(0xFFA8071A)),
                      ),
                    ],
                  ),
                ),
              if (_successResponse != null)
                Card(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: Color(0xFFB7EB8F)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.check_circle_rounded,
                                color: Color(0xFF52C41A)),
                            const SizedBox(width: 8),
                            const Text(
                              '성공 응답 수신',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF237804),
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF6FFED),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFB7EB8F)),
                              ),
                              child: Text(
                                '모델: ${_successResponse!.model}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF389E0D),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SelectableText(
                          '서비스: ${_successResponse!.service} | 상태: ${_successResponse!.status}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const Divider(height: 24),
                        const Text(
                          'AI 답변 내용:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: navy,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9FAFC),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: SelectableText(
                            _successResponse!.answer,
                            style: const TextStyle(fontSize: 14, height: 1.5),
                          ),
                        ),
                      ],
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
