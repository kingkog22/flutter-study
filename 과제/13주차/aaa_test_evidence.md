# StepUp 13주차 대표 AAA 테스트 실행 근거 (`aaa_test_evidence.md`)

> **작성 일시**: 2026-12-03  
> **대상 프로젝트**: `step_up` (`<PROJECT_ROOT>/step_up`)  
> **테스트 유형 구분**: **Mock 기반 자동화 위젯·단위 테스트** (실제 Gemini API 호출 및 실제 브라우저 화면 캡처와 명확히 구분)

---

## 1. 적용한 스킬·규칙·워크플로우 정보

- **적용한 스킬 경로**:
  - [.agents/skills/effective-dart/SKILL.md](./.agents/skills/effective-dart/SKILL.md)
  - [.agents/skills/stepup-dev-review/SKILL.md](./.agents/skills/stepup-dev-review/SKILL.md)
- **적용한 작업 규칙**: [AGENTS.md](./AGENTS.md)
- **적용한 워크플로우**: [.agents/workflows/stepup-dev-review.md](./.agents/workflows/stepup-dev-review.md) (1단계 요청 분석 ~ 7단계 결과 기록 및 보고 전 과정 수행)
- **기준 요구사항 문서**: [PRD.md](./PRD.md) (9장 8개 검사 기준), [review_before.md](./review_before.md) (원형 보존)

---

## 2. 13주차 대표 AAA 테스트 사례 및 테스트 방식 선택 이유

### 2.1 대표 검사 사례
> **AI 추천 공부 항목 중 사용자가 선택한 항목만 실제 공부 목록에 등록되는지 확인**

### 2.2 단위 테스트보다 위젯 테스트를 선택한 이유
- **단위 테스트의 한계**: `AiStudyRecommendation.fromRawAnswer()` 같은 단위 테스트는 JSON 파싱 로직만 검증할 뿐, 사용자가 추천 다이얼로그에서 체크박스를 탭해 특정 항목을 선택 해제하고 `선택한 항목 추가하기` 버튼을 눌렀을 때 실제 `HomePage`의 공부 목록(`StudyTask`)과 `SharedPreferences`에 반영되는지, 다른 시험 과목과 섞이지 않는지 검증할 수 없다.
- **위젯 테스트 선택 이유**: `StepUpApp`에 Mock HTTP 클라이언트(`MockClient`)와 Mock `SharedPreferences`를 연결한 **위젯(통합 흐름) 테스트**를 사용하면, 실제 Gemini API 비용·토큰 노출·응답 비결정성을 배제하면서도 **`AI 추천받기` 버튼 탭 → 추천 다이얼로그 표시 → 3개 중 2개만 선택 → 추가 확정 → 실제 홈 공부 목록 UI 갱신 및 과목 연결(`examId`) 확인**까지 실제 사용자 시나리오 전체를 결정론적이고 반복 가능하게 검증할 수 있다.

### 2.3 Mock 위젯 테스트 vs 실제 Gemini API 검증 구분
- **Mock 위젯 테스트로 검증한 범위**: 클라이언트 프롬프트 생성, 다이얼로그 UI 렌더링, 체크박스 개별 선택·해제, 선택 항목만 공부 목록 등록, 미선택 항목 제외, 기존 항목 유지, 과목 연결(`examId`), 중복 차단, Mock `SharedPreferences` 저장·재로딩, 모바일 360/375px 레이아웃, HTTP 401 메모리 토큰 초기화.
- **실제 Gemini API 검증(미실행·확인 불가)**: 실제 Cloudflare Worker 프록시 서버 통신, 실제 `TEST_TOKEN` 인증 성공, 실제 Gemini LLM의 추천 문구 품질·이해도 반영도, 실제 브라우저 `localStorage` 영속성.

---

## 3. 대표 AAA 테스트 파일 경로 및 핵심 코드

- **테스트 파일 경로**: [test/ai_recommendation_aaa_test.dart](./test/ai_recommendation_aaa_test.dart) (`L31-L163`)

```dart
testWidgets(
  '대표 AAA 테스트: AI 추천 공부 항목 3개 중 선택한 2개만 실제 공부 목록에 등록되고 기존 항목 유지 및 과목 연결 검증',
  (WidgetTester tester) async {
    // Arrange (준비): 시험 2개(운영체제, 자료구조), 기존 공부 항목 1개, Mock AI 응답 3개 준비
    // 실제 API 키나 실제 인증 토큰은 사용하지 않음 (MockClient + 메모리 더미 토큰)
    ...
    final mockProxyService = GeminiProxyService(
      client: mockClient,
      tokenProvider: MemoryTokenProvider('mock_only_token'),
    );
    await tester.pumpWidget(StepUpApp(proxyService: mockProxyService));
    ...

    // Act (실행): AI 추천 실행 -> 3개 중 1개 선택 해제(2개만 선택) -> 선택한 항목 추가 클릭
    final aiBtn = find.text('AI 추천받기');
    await tester.ensureVisible(aiBtn);
    await tester.tap(aiBtn);
    await tester.pumpAndSettle();

    final unselectedItem = find.text('파일 시스템 아이노드 실전 응용 서술형 연습');
    await tester.ensureVisible(unselectedItem);
    await tester.tap(unselectedItem);
    await tester.pumpAndSettle();

    await tester.tap(find.text('선택한 항목 추가하기 (2개)'));
    await tester.pumpAndSettle();

    // Assert (검증): 선택 2개 추가, 미선택 1개 제외, 기존 항목 유지, 과목 연결 확인
    expect(find.text('2개의 AI 추천 항목이 공부 목록에 추가되었습니다.'), findsOneWidget);
    expect(find.text('교착 상태 4가지 조건 정리'), findsOneWidget);
    expect(find.text('세마포어 기초 개념과 생산자-소비자 예제 풀이'), findsOneWidget);
    expect(find.text('LRU 페이지 교체 유형별 계산 문제 5문항'), findsOneWidget);
    expect(find.text('파일 시스템 아이노드 실전 응용 서술형 연습'), findsNothing);
    expect(savedTasks.length, 3);
    expect(savedTasks.every((t) => t.examId == 'exam_os'), isTrue);
  },
);
```

---

## 4. 수정 전후 동일 조건 비교 및 AAA 판정표

| 구분 | 테스트 항목 | 테스트 방식 | 준비 상태 (Arrange) | 실행 행동 (Act) | 기대 결과 (Expected) | 실제 결과 (Actual) | 판정 |
| :---: | :--- | :---: | :--- | :--- | :--- | :--- | :---: |
| **대표 사례** | 추천 3개 중 선택 2개만 공부 목록 등록 | 위젯 (Mock) | 시험 2개(`운영체제`, `자료구조`), 기존 항목 1개, Mock AI 3개 항목 | AI 추천 열기 → 1개 해제(2개 선택) → 추가 클릭 → 타 과목 전환 | 선택 2개 추가, 미선택 1개 제외, 기존 1개 유지, `examId == 'exam_os'` | 기대와 100% 일치 (저장 3건 모두 `exam_os`, 자료구조 미혼입) | **통과** |
| **별도 테스트** | AI 추천 항목 로컬 저장 및 재로딩 유지 | 위젯 (Mock) | 시험 1개, 기존 항목 1개, Mock AI 2개 항목 | 2개 등록 → 새 `StepUpApp` 재마운트 | 재로딩 후 기존 1개 + 신규 2개 = 3개 유지, 고유 ID 3개 | 기대와 100% 일치 (`reloadedTasks.length == 3`, `uniqueIds.length == 3`) | **통과** |
| **별도 테스트** | 실제 앱 흐름 중복 공부 항목 등록 방지 | 위젯 (Mock) | 시험 1개, 기존 항목 1개, Mock AI(중복 1개 + 신규 1개) | AI 추천 실행 → 추가 클릭 | 중복 항목 제외, 기존 1개 유지 + 신규 1개 추가 = 총 2개 | 기대와 100% 일치 (`savedTasks.length == 2`) | **통과** |
| **별도 테스트** | 단원 이해도별 학습 방식 프롬프트 지시 | 단위 | `어려움`/`보통`/`잘 알고 있음` 3개 단원 시험 | `buildStructuredExamPrompt()` 호출 | 기초 개념·예제 / 핵심 복습·유형별 문제 / 응용·실전 연습 문구 포함 | 수정 후 3개 지시 모두 포함 확인 | **통과** |
| **수정 전후 비교** | 모바일 360px 초과 배지 오버플로 검사 | 위젯 (Mock) | `360x640` 뷰포트, 하루 60분 / 선택 90분(초과) | `AiStudyRecommendationDialog` 렌더링 | `RenderFlex overflow` 0건 (`takeException() == null`) | **수정 전 실패**: `L504` 50px + `L701` 232px 오버플로 재현<br>**수정 후 통과**: 예외 0건 | **재현 후 수정 통과** |
| **수정 전후 비교** | 모바일 375px 초과 배지 오버플로 검사 | 위젯 (Mock) | `375x667` 뷰포트, 하루 60분 / 선택 90분(초과) | `AiStudyRecommendationDialog` 렌더링 | `RenderFlex overflow` 0건 (`takeException() == null`) | **수정 전 실패**: `L504` 35px + `L701` 217px 오버플로 재현<br>**수정 후 통과**: 예외 0건 | **재현 후 수정 통과** |
| **수정 전후 비교** | HTTP 401 실패 시 메모리 토큰 초기화 | 위젯 (Mock) | `invalid_mock_token` + HTTP 401 Mock 응답 | `AiStudyRecommendationDialog` 요청 실행 | 401 안내 표시 및 `tokenProvider.getToken() == null` | **수정 전 실패**: `'invalid_mock_token'` 잔존<br>**수정 후 통과**: `null` 초기화 + `토큰 다시 입력` 버튼 표시 | **재현 후 수정 통과** |
| **미실행** | 실제 Gemini API 호출 및 실제 브라우저 새로고침 | 실환경 수동 | 실제 `TEST_TOKEN` 및 PC/모바일 브라우저 | 브라우저 실행 및 실제 추천·새로고침 | 실제 응답 품질·영속성 정상 동작 | 이번 단계에서 미실행 (화면 캡처 없음) | **확인 불가 (미실행)** |

---

## 5. 실제 테스트 실행 명령어 및 원시 출력 근거

> 실제 화면 캡처는 수행하지 않았으므로 아래 터미널 실행 출력을 객관적 검증 근거로 사용한다.

### 5.1 수정 전 재현 테스트 실행 출력 (실패 재현 근거)
- **명령어**: `flutter test test/ai_recommendation_aaa_test.dart`
- **주요 출력 (발췌)**:
```text
00:00 +0: 수정 전 재현 테스트 (Baseline Reproduction) 모바일 360px 화면에서 하루 공부 가능 시간 초과 배지 표시 시 오버플로 여부 확인
A RenderFlex overflowed by 50 pixels on the right.
  Row Row:<PROJECT_ROOT>/lib/ai_study_recommendation_dialog.dart:504:25
A RenderFlex overflowed by 232 pixels on the right.
  Row Row:<PROJECT_ROOT>/lib/ai_study_recommendation_dialog.dart:701:31

00:01 +0 -1: 수정 전 재현 테스트 (Baseline Reproduction) 모바일 375px 화면에서 하루 공부 가능 시간 초과 배지 표시 시 오버플로 여부 확인
A RenderFlex overflowed by 35 pixels on the right.
  Row Row:<PROJECT_ROOT>/lib/ai_study_recommendation_dialog.dart:504:25
A RenderFlex overflowed by 217 pixels on the right.
  Row Row:<PROJECT_ROOT>/lib/ai_study_recommendation_dialog.dart:701:31

00:02 +0 -2: 수정 전 재현 테스트 (Baseline Reproduction) HTTP 401 인증 실패 시 잘못된 메모리 토큰 초기화 여부 확인
Expected: null
  Actual: 'invalid_mock_token'
00:02 +0 -3: Some tests failed.
```

### 5.2 수정 후 대표 AAA 및 보완 테스트 실행 출력 (통과 근거)
- **명령어**: `flutter test test/ai_recommendation_aaa_test.dart --reporter expanded`
- **실제 출력**:
```text
00:00 +0: loading <PROJECT_ROOT>/test/ai_recommendation_aaa_test.dart
00:00 +0: 13주차 대표 AAA 테스트 및 2차 검사 보완 테스트 대표 AAA 테스트: AI 추천 공부 항목 3개 중 선택한 2개만 실제 공부 목록에 등록되고 기존 항목 유지 및 과목 연결 검증
00:02 +1: 13주차 대표 AAA 테스트 및 2차 검사 보완 테스트 AAA 테스트: AI 추천으로 등록된 공부 항목이 Mock SharedPreferences에 저장되고 앱 재로딩 후에도 유지되는지 검증
00:02 +2: 13주차 대표 AAA 테스트 및 2차 검사 보완 테스트 AAA 테스트: 실제 앱 등록 흐름에서 기존 공부 항목과 중복된 AI 추천 항목이 차단되고 신규 항목만 등록되는지 검증
00:03 +3: 13주차 대표 AAA 테스트 및 2차 검사 보완 테스트 AAA 단위 테스트: 단원별 이해도(어려움/보통/잘 알고 있음)별 학습 방식 지시가 프롬프트에 포함되는지 검증
00:03 +4: 13주차 대표 AAA 테스트 및 2차 검사 보완 테스트 동일 조건 재검사: 모바일 360px 화면에서 하루 공부 가능 시간 초과 배지 표시 시 오버플로 없음 검증
00:03 +5: 13주차 대표 AAA 테스트 및 2차 검사 보완 테스트 동일 조건 재검사: 모바일 375px 화면에서 하루 공부 가능 시간 초과 배지 표시 시 오버플로 없음 검증
00:03 +6: 13주차 대표 AAA 테스트 및 2차 검사 보완 테스트 동일 조건 재검사: HTTP 401 인증 실패 시 잘못된 메모리 토큰 초기화 및 재인증 안내 버튼 표시 검증
GeminiProxyException 발생: GeminiProxyException(GeminiProxyErrorType.unauthorized, statusCode: 401): 인증에 실패했습니다(401). TEST_TOKEN을 다시 확인해 주세요.
00:03 +7: All tests passed!
```

### 5.3 전체 회귀 테스트 및 정적 분석 실행 출력
- **전체 테스트 명령어**: `flutter test`
- **전체 테스트 결과**: `00:10 +44: All tests passed!` (기존 37건 + 신규 7건 = **총 44건 전원 통과**)
- **정적 분석 명령어**: `flutter analyze`
- **정적 분석 결과**: `6 issues found. (ran in 4.7s)` — Error 0, Warning 0, Info 6건(보류한 `deprecated_member_use` 6건만 잔존; 기존 14건 대비 단순 문법 8건 해소)

---

## 6. 실제 브라우저에서 추가로 수동 검사해야 할 항목

1. **실제 Gemini API 추천 품질 확인**: `어려움`/`보통`/`잘 알고 있음` 단원이 섞인 시험에서 `AI 추천받기` 실행 시 이해도에 맞는 학습 방식과 구체적 항목·유효 시간이 생성되는지 확인
2. **실제 401 토큰 오입력 → 재입력 복구 흐름 확인**: 의도적으로 잘못된 토큰 입력 → 401 오류 화면에서 `토큰 다시 입력` 클릭 → 다시 `AI 추천받기` 클릭 시 토큰 입력 창이 다시 열리고 올바른 토큰 입력 후 정상 추천되는지 확인
3. **실제 브라우저 새로고침(F5) 영속성 확인**: AI 추천 항목 중 일부만 선택해 추가한 뒤 브라우저를 새로고침했을 때 선택한 항목만 유지되고 미선택 항목은 없는지 확인
4. **모바일 브라우저(360px~375px) 실기기/DevTools 시각 확인**: `하루 공부 가능 시간 초과` 배지가 표시될 때 상단 헤더·하단 요약 바가 자연스럽게 줄바꿈되고 오버플로 경고 없이 표시되는지 확인

---

## 7. 변경 커밋 링크

- **변경 커밋 링크 (테스트 코드 및 제출 자료 반영 커밋)**: https://github.com/kingkog22/flutter-study/commit/508b57b98b73499e5ba9249dc276e29f9973f234 (`508b57b`)
