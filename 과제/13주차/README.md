# StepUp 13주차 과제 최종 제출 보고서

> **프로젝트**: `StepUp` (`step_up`) — Flutter 기반 대학생 맞춤형 시험 대비 AI 학습 코치 웹앱  
> **제출 경로**: GitHub `과제/13주차/README.md` (원본 작성 파일: `step_up/week13_submission.md`)  
> **작성 기준**: `PRD.md`, `AGENTS.md`, `review_before.md`, `review_after.md`, `aaa_test_evidence.md`, `skill_reuse_evidence.md`, `task_checklist.md`, `test/ai_recommendation_aaa_test.dart` 및 『플러터 엔지니어링』 16.2~16.3.2(423~427쪽)

---

## 01. 프로젝트 및 검사 대상

### 1.1 StepUp 프로젝트 소개
- **서비스명**: StepUp (스텝업)
- **제품 유형**: Flutter 기반 반응형 웹앱 (PC 데스크톱 및 모바일 브라우저 지원)
- **핵심 목적**: 시험 일정, 시험 범위 단원 및 단원별 이해도를 바탕으로 AI 맞춤형 공부 계획을 제안하고, 사용자가 직접 필요한 항목만 선택해 공부 목록·타이머·학습 진행률·공부 시간 기록으로 실천할 수 있도록 돕는다.

### 1.2 대표 검사 대상
- **검사 사례**: **AI 추천 공부 항목 중 사용자가 선택한 항목만 실제 공부 목록에 등록되는지 검증**

### 1.3 관련 `PRD.md` 요구사항 인용
- **제품 원칙** (`PRD.md` 1장, L14):
  > *"AI는 추천하고, 사용자가 결정한다. AI 추천은 참고 제안이며 성적 달성을 보장하지 않는다."*
- **핵심 사용자 흐름 — 사용자 선택** (`PRD.md` 3장 4번, L32):
  > *"사용자가 필요한 추천 항목만 개별 선택해 공부 목록에 추가한다. 공부 항목의 직접 추가·수정·삭제도 가능하다."*
- **핵심 기능 규칙 — AI 추천 원칙** (`PRD.md` 5장, L90):
  > *"이해도가 낮은 단원은 기초 개념·예제 중심, 높은 단원은 응용·실전 연습 중심으로 제안한다. 사용자가 선택하지 않은 항목은 자동 추가하지 않는다."*
- **13주차 검사 기준 4·5번** (`PRD.md` 9.2장, L159~L160):
  > *"4. 사용자에 의한 추천 항목 개별 선택 가능 여부: AI 추천 다이얼로그에서 사용자가 각 추천 항목의 체크박스를 개별 선택·해제하거나 전체 선택·해제할 수 있고, 선택 개수 및 총 예상 소요 시간(하루 가능 시간 초과 여부 포함)이 실시간 갱신되는지 확인"*  
  > *"5. 선택한 항목만 공부 목록에 등록되는지 여부: 사용자가 선택한 항목만 현재 시험의 공부 목록(`StudyTask`)에 추가되며, 선택 해제한 항목이나 다이얼로그 취소 시에는 공부 목록에 자동 추가되지 않는지 확인"*

---

## 02. 테스트 유형 비교 및 선택 이유

『플러터 엔지니어링』 16.2(423~427쪽)에서는 플러터 테스트를 **단위 테스트 → 위젯 테스트 → 통합 테스트** 단계로 구분하며, 통합 테스트와 **종단 간 테스트(E2E)**를 별도로 구분한다. 하위 단계일수록 실행 속도가 빠르고 유지 비용이 낮으며, 상위 단계로 갈수록 검사 범위와 신뢰도가 높아지지만 실행·유지 비용이 증가한다.

### 2.1 테스트 유형별 검사 범위 및 StepUp 적용 구분

| 테스트 유형 | 검사 범위 및 특징 | StepUp 적용 예시 | 수행 구분 |
| :--- | :--- | :--- | :---: |
| **단위 테스트 (Unit Test)** | 개별 함수·메서드·클래스 및 순수 비즈니스 로직 검증 (속도 매우 빠름, 유지 비용 낮음) | • `AiStudyRecommendation.buildStructuredExamPrompt()` 이해도별 지시 검증<br>• `AiStudyRecommendation.fromRawAnswer()` JSON 파싱·제어 문자 정제·시간 정규화<br>• `GeminiProxyService` HTTP 오류 코드 매핑·캐시·동시 요청 제어 | **실제 수행** (18건: 기존 17건 + 신규 1건) |
| **위젯 테스트 (Widget Test)** | UI 렌더링, 사용자 상호작용(탭·선택), 위젯 상태 변화 검증 (중간 속도·비용) | • **대표 사례**: `StepUpApp`에서 AI 추천 3개 중 2개만 선택·추가 시 실제 공부 목록·과목 연결·Mock 저장 반영 검증<br>• AI 추천 항목 Mock 저장 및 앱 재로딩 유지, 중복 차단<br>• 모바일 360px/375px 초과 배지 레이아웃, HTTP 401 토큰 초기화 | **실제 수행** (26건: 기존 20건 + 신규 6건) |
| **통합 테스트 (Integration Test)** | 여러 위젯·서비스·저장소 간 실제 앱 연동 흐름을 실행 환경에서 검증 (비용 높음) | • `integration_test` 패키지 기반 실제 브라우저/디바이스에서 시험 등록 → AI 추천 → 타이머 → 공부 기록 전체 화면 흐름 자동 검증 | **향후 가능 (미수행)** |
| **종단 간 테스트 (E2E Test)** | 실제 백엔드(Cloudflare Worker + Gemini API)와 실제 사용자 브라우저(`localStorage`)까지 포함한 전체 시스템 검증 (신뢰도 최고, 비용 최고) | • 실제 `TEST_TOKEN` 입력 후 실시간 Gemini API 응답 품질 확인, 실제 브라우저 새로고침(F5) 후 데이터 영속성 수동/자동 검증 | **향후 가능 (미수행)** |

### 2.2 대표 사례에서 단위 테스트가 아닌 위젯 테스트를 선택한 이유
1. **단위 테스트의 범위 한계**: `AiStudyRecommendation.fromRawAnswer()` 같은 단위 테스트는 JSON 파싱 결과만 확인할 뿐, 사용자가 `AiStudyRecommendationDialog`에서 특정 항목의 체크를 해제하고 `선택한 항목 추가하기` 버튼을 눌렀을 때 실제 `HomePage`의 공부 목록(`StudyTask`) UI와 `SharedPreferences`에 선택 항목만 반영되고 다른 시험 과목과 섞이지 않는지 검증할 수 없다.
2. **위젯 테스트의 적합성**: `StepUpApp`에 `MockClient`와 Mock `SharedPreferences`를 연결한 위젯 테스트를 선택함으로써, 실제 Gemini API 비용·인증 토큰 노출·LLM 응답 비결정성을 배제하면서도 **`AI 추천받기` 탭 → 다이얼로그 렌더링 → 1개 선택 해제 → 2개 추가 확정 → 실제 홈 공부 목록 UI 및 과목 연결 확인**까지 사용자 관점의 핵심 동작을 빠르고 반복 가능하게 검증할 수 있었다.

---

## 03. AAA 패턴 적용

『플러터 엔지니어링』 16.3.1~16.3.2에 따라 **Arrange(준비) – Act(실행) – Assert(검증)** 구조를 명확히 분리하고, 테스트의 **명확성·완전성·독립성·문서 역할·명확한 실패 메시지**를 충족하도록 대표 테스트를 작성했다.

- **테스트 파일 경로**: [`test/ai_recommendation_aaa_test.dart`](./test/ai_recommendation_aaa_test.dart) (`L31-L172`)
- **테스트명**: `대표 AAA 테스트: AI 추천 공부 항목 3개 중 선택한 2개만 실제 공부 목록에 등록되고 기존 항목 유지 및 과목 연결 검증`

### 3.1 단계별 적용 내용
- **Arrange (준비, `L34-L116`)**:
  - 뷰포트 `1200x900` 설정 및 `addTearDown`으로 테스트 독립성 확보
  - 시험 2개(`운영체제` `exam_os`, `자료구조` `exam_ds`)와 `운영체제`의 기존 공부 항목 1개(`'교착 상태 4가지 조건 정리'`)를 `SharedPreferences.setMockInitialValues`에 초기화
  - 서로 다른 공부 항목 3개를 JSON으로 반환하는 `MockClient`와 더미 메모리 토큰(`MemoryTokenProvider('mock_only_token')`)으로 `GeminiProxyService` 구성 후 `StepUpApp(proxyService: mockProxyService)` 마운트 (실제 API 키 및 실제 인증 토큰 미사용)
- **Act (실행, `L118-L137`)**:
  - `'AI 추천받기'` 버튼 클릭 → 추천 다이얼로그 표시 및 초기 `'선택 3개 · 총 105분'` 확인
  - 3번째 추천 항목(`'파일 시스템 아이노드 실전 응용 서술형 연습'`)을 탭하여 선택 해제 → `'선택 2개 · 총 75분'` 갱신 확인
  - `'선택한 항목 추가하기 (2개)'` 버튼 클릭
- **Assert (검증, `L139-L170`)**:
  - 스낵바 `'2개의 AI 추천 항목이 공부 목록에 추가되었습니다.'` 표시 확인
  - 기존 항목 1개 + 선택한 2개 항목이 홈 공부 목록에 표시되고, 선택 해제한 1개 항목은 미표시(`findsNothing`) 확인
  - Mock `SharedPreferences`의 `stepup_tasks_v2`를 디코딩해 총 3건, 모두 `examId == 'exam_os'`, 미선택 항목 미포함 확인
  - `'자료구조'` 과목 탭 전환 시 추가된 운영체제 항목이 섞이지 않음(`findsNothing`) 확인

### 3.2 대표 테스트 핵심 코드 발췌 (`test/ai_recommendation_aaa_test.dart`)

```dart
// Arrange (준비): 시험 2개, 기존 항목 1개, Mock AI 응답 3개 설정
SharedPreferences.setMockInitialValues({
  'stepup_exams_v2': jsonEncode([examOs.toMap(), examDs.toMap()]),
  'stepup_tasks_v2': jsonEncode([existingTask.toMap()]),
  'stepup_sessions_v1': jsonEncode([]),
});
final mockProxyService = GeminiProxyService(
  client: mockClient,
  tokenProvider: MemoryTokenProvider('mock_only_token'),
);
await tester.pumpWidget(StepUpApp(proxyService: mockProxyService));

// Act (실행): AI 추천 열기 -> 3번째 항목 해제(2개 선택) -> 추가 클릭
await tester.tap(find.text('AI 추천받기'));
await tester.pumpAndSettle();
await tester.tap(find.text('파일 시스템 아이노드 실전 응용 서술형 연습'));
await tester.pumpAndSettle();
await tester.tap(find.text('선택한 항목 추가하기 (2개)'));
await tester.pumpAndSettle();

// Assert (검증): 선택 2개 추가, 미선택 1개 제외, 기존 항목 유지, 과목 연결 확인
expect(find.text('교착 상태 4가지 조건 정리'), findsOneWidget);
expect(find.text('세마포어 기초 개념과 생산자-소비자 예제 풀이'), findsOneWidget);
expect(find.text('LRU 페이지 교체 유형별 계산 문제 5문항'), findsOneWidget);
expect(find.text('파일 시스템 아이노드 실전 응용 서술형 연습'), findsNothing);
expect(savedTasks.length, 3);
expect(savedTasks.every((t) => t.examId == 'exam_os'), isTrue);
```

---

## 04. 기대 결과 및 실제 실행 결과

### 4.1 신규 AAA 테스트 및 동일 조건 재검사 판정표 (7건 + 미실행 1건)

| 구분 | 테스트 항목 | 기대 결과 | 실제 결과 | 판정 |
| :---: | :--- | :--- | :--- | :---: |
| **대표 AAA** | 추천 3개 중 선택 2개만 실제 공부 목록 등록 | 선택 2개 추가, 미선택 1개 제외, 기존 1개 유지, `examId == 'exam_os'`, 타 과목 미혼입 | 화면·`stepup_tasks_v2`(3건 모두 `exam_os`)·타 과목 전환 검증 100% 일치 | **통과** |
| **보완 AAA** | AI 추천 항목 Mock 저장 및 앱 재로딩 유지 | 새 `StepUpApp` 재마운트 후 기존 1개 + 신규 2개 = 3개 유지, 고유 ID 3개 | `reloadedTasks.length == 3`, `uniqueIds.length == 3`, 3개 항목 화면 표시 | **통과** |
| **보완 AAA** | 실제 앱 흐름 중복 공부 항목 등록 방지 | 기존 항목과 대소문자·공백만 다른 중복 항목 제외, 신규 1개만 추가(총 2개) | 중복 항목 제외 후 신규 1개 추가, `savedTasks.length == 2` | **통과** |
| **보완 AAA** | 단원 이해도별 학습 방식 프롬프트 지시 (단위) | `어려움`/`보통`/`잘 알고 있음` 3단계 학습 방식 지시 문구 포함 | 수정 후 3개 지시 문구 모두 포함 확인 | **통과** |
| **재검사** | 모바일 360px 초과 배지 오버플로 검사 | `RenderFlex overflow` 0건 (`takeException() == null`) | 수정 전: `L504` 50px + `L701` 232px 실패 → 수정 후: 예외 0건 | **통과** |
| **재검사** | 모바일 375px 초과 배지 오버플로 검사 | `RenderFlex overflow` 0건 (`takeException() == null`) | 수정 전: `L504` 35px + `L701` 217px 실패 → 수정 후: 예외 0건 | **통과** |
| **재검사** | HTTP 401 실패 시 잘못된 메모리 토큰 초기화 | 401 안내 + `토큰 다시 입력` 버튼 + `tokenProvider.getToken() == null` | 수정 전: `'invalid_mock_token'` 잔존 실패 → 수정 후: `null` 초기화 | **통과** |
| **실환경** | 실제 Gemini API 호출 및 실제 브라우저 새로고침 | 실제 AI 추천 품질 및 브라우저 `localStorage` 영속성 확인 | 별도 수행 증빙 없음 (자동 테스트 환경 미실행) | **확인 불가 (미실행)** |

### 4.2 기존 문서에 기록된 실제 실행 명령어 및 터미널 출력 근거

1. **신규 AAA 및 재검사 테스트 단독 실행** (`aaa_test_evidence.md` 5.2장 기록):
   - 실행 명령어: `flutter test test/ai_recommendation_aaa_test.dart --reporter expanded`
   - 실행 결과 (**7건 전원 통과**):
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

2. **전체 자동화 테스트 실행** (`review_after.md` 5장, `aaa_test_evidence.md` 5.3장 기록):
   - 실행 명령어: `flutter test`
   - 실행 결과: **`00:10 +44: All tests passed!`** (종료 코드 `0` — 기존 보존 37건 + 신규 7건 = **총 44건 전체 통과**)
     - `test/ai_study_recommendation_test.dart`: 8건 통과
     - `test/gemini_proxy_service_test.dart`: 9건 통과
     - `test/widget_test.dart`: 20건 통과 (무수정 보존)
     - `test/ai_recommendation_aaa_test.dart`: 7건 통과

3. **정적 분석 실행** (`review_after.md` 4장 기록):
   - 실행 명령어: `flutter analyze`
   - 실행 결과: **Error 0건, Warning 0건, Info 6건** (`6 issues found. (ran in 4.7s)` — 1차 14건 대비 단순 문법 8건 해소, 신규/수정 코드 이슈 0건)

### 4.3 제출 복사본(`과제/13주차`) 재검증 실행 결과

GitHub 제출용 복사본(`과제/13주차`, `lib/gemini_proxy_service.dart` 엔드포인트 환경변수화 적용 후)에서 실제 API 호출 없이 아래 명령어를 순차 실행해 재현 가능성을 검증하였다.

| 순서 | 실행 명령어 (`과제/13주차` 루트) | 종료 코드 | 실제 실행 결과 | 판정 |
| :---: | :--- | :---: | :--- | :---: |
| **1** | `flutter pub get` | `0` | `Got dependencies!` (의존성 정상 해석) | **통과** |
| **2** | `flutter test test/ai_recommendation_aaa_test.dart --reporter expanded` | `0` | `00:01 +7: All tests passed!` (신규 AAA·재검사 7건 전원 통과) | **통과** |
| **3** | `flutter test` | `0` | `00:05 +44: All tests passed!` (전체 자동화 테스트 44건 전원 통과) | **통과** |
| **4** | `flutter analyze` | `1` | Windows 한글 경로(`과제/13주차`)에서 Flutter CLI LSP 클라이언트의 `FormatException: Unexpected end of input`으로 `analysis server exited with code 255` 오류 발생 | **실행 실패 (한글 경로 도구 오류)** |
| **4-보조** | `dart analyze` | `0` | `6 issues found.` — **Error 0건, Warning 0건**, 기존 보류 `deprecated_member_use` Info 6건만 검출 (`lib/gemini_proxy_service.dart` 포함 신규 이슈 0건) | **보조 검증 통과** |

- **참고**: `flutter analyze`는 제출본 코드 오류가 아니라, 교수님 지정 경로에 한글(`과제/13주차`)이 포함될 때 Windows Flutter CLI가 LSP 초기화 JSON을 전송하는 과정에서 발생하는 경로 인코딩 오류로 중단되었다. 동일 제출 복사본에서 `dart analyze`를 실행해 Error 0건·Warning 0건·기존 Info 6건과 일치함을 별도 확인하였다.

---

## 05. 스킬 및 워크플로우 적용 결과

### 5.1 적용한 규칙·스킬·워크플로우 경로
- **작업 규칙**: `AGENTS.md` — 사전 PRD·기존 구현 확인, `review_before.md` 및 기존 `SharedPreferences` 저장 키 보호, 최소 범위 수정, Mock vs 실환경 구분, 민감정보 노출 금지, 미실행 허위 통과 금지, 미확인 문제 단정 금지
- **적용 스킬 경로**:
  - `.agents/skills/effective-dart/SKILL.md`
  - `.agents/skills/stepup-dev-review/SKILL.md`
- **적용 워크플로우 경로**:
  - `.agents/workflows/stepup-dev-review.md` (1단계 요청 분석 ~ 7단계 결과 기록 및 보고)

### 5.2 적용 전(`review_before.md`) vs 적용 후(`review_after.md`) 검사 결과 비교

| 번호 | PRD 9장 검사 기준 | 적용 전 (1차) | 적용 후 (2차) | 개선 및 근거 요약 |
| :---: | :--- | :---: | :---: | :--- |
| 1 | 시험 정보의 AI 요청 반영 여부 | 충족 | **충족** (Mock/코드) | 기존 미등록 차단 및 프롬프트 전달 회귀 통과 |
| 2 | 단원별 이해도의 AI 추천 반영 여부 | 부분 충족 | **부분 충족** (프롬프트 보완 / 실 API 미확인) | 이해도 3단계 학습 방식 지시 추가 및 단위 테스트 통과 |
| 3 | 구체적인 공부 항목과 예상 소요 시간 제공 여부 | 부분 충족 | **부분 충족** (파서 충족 / 실 API 미확인) | 유효 시간 정규화 및 파서 통과 유지 |
| 4 | 사용자에 의한 추천 항목 개별 선택 가능 여부 | 부분 충족 | **충족** (Mock 위젯 기준) | 360·375px 오버플로 재현→수정→재검사 통과 |
| 5 | 선택한 항목만 공부 목록에 등록되는지 여부 | 부분 충족 | **충족** (Mock 위젯 기준) | 대표 AAA 위젯 테스트로 실제 앱 등록 흐름 검증 통과 |
| 6 | 중복 공부 항목 등록 방지 여부 | 부분 충족 | **충족** (Mock 위젯 기준) | 실제 앱 등록 흐름 중복 차단 AAA 위젯 테스트 통과 |
| 7 | AI 응답 오류 처리 여부 | 부분 충족 | **부분 충족** (401 개선 / 실 네트워크 미확인) | 401 토큰 초기화 수정→재검사 통과 |
| 8 | 등록된 공부 항목의 로컬 저장 및 유지 여부 | 부분 충족 | **부분 충족** (Mock 재로딩 충족 / 실 브라우저 미확인) | Mock `SharedPreferences` 저장·재로딩 테스트 통과 |

### 5.3 실제 재현된 오류, 최소 수정 및 동일 조건 재검사 결과
1. **모바일 360px·375px `하루 공부 가능 시간 초과` 배지 오버플로**:
   - **수정 전 재현**: `360x640`에서 `L504` **50px** + `L701` **232px**, `375x667`에서 `L504` **35px** + `L701` **217px** `RenderFlex overflow` 실제 발생
   - **최소 수정**: `lib/ai_study_recommendation_dialog.dart`의 상단 헤더 바 및 하단 요약 바를 `Row`+`Spacer`에서 `Wrap`으로 변경
   - **동일 조건 재검사**: `360x640`, `375x667` 모두 `takeException() == null` 통과
2. **HTTP 401 인증 실패 시 잘못된 메모리 토큰 고착**:
   - **수정 전 재현**: 401 응답 후에도 `tokenProvider.getToken()`이 `'invalid_mock_token'`으로 유지되어 재시도 불가
   - **최소 수정**: `lib/ai_study_recommendation_dialog.dart`에서 `GeminiProxyErrorType.unauthorized` 발생 시 `MemoryTokenProvider.clear()` 호출 및 `토큰 다시 입력` 버튼 안내 추가 (기존 인증 아키텍처 보존)
   - **동일 조건 재검사**: `tokenProvider.getToken() == null` 및 `토큰 다시 입력` 버튼 표시 통과
3. **단원별 이해도 학습 방식 프롬프트 누락 & 단순 린트 8건**:
   - `lib/ai_study_recommendation_model.dart`에 이해도 3단계 학습 방식 지시 추가(단위 테스트 통과), `lib/main.dart`·`lib/exam_form_page.dart` 단순 문법 린트 8건 정리 (`flutter analyze` 14건 → 6건)

### 5.4 새 대화 스킬 재호출 실습 수행 여부
- **확인 결과**: **수행 완료 (별도 증빙 작성: [`skill_reuse_evidence.md`](./skill_reuse_evidence.md))**
- **실행 맥락 구분**:
  - **사용자 작업 환경 확인 내용**: 기존 1·2차 검사 및 보고서 작성(2026-12-03)과 분리된 새로운 대화 세션(2026-12-05)에서 이전 대화 메모리에 의존하지 않고 `AGENTS.md`, `PRD.md`, `.agents/skills/effective-dart/SKILL.md`, `.agents/skills/stepup-dev-review/SKILL.md`, `.agents/workflows/stepup-dev-review.md`를 직접 다시 읽어 절차를 재적용하였다.
  - **실제 실행 기록 근거**: 기존 대표 사례(시험 2개·신규 추천 3개 중 사용자 선택 2개 등록)와 다른 시작 상태·입력(시험 1개 `알고리즘`, 기존 항목 `'DP 배낭 문제 점화식 정리'`, Mock AI 중복 항목 `'  dp 배낭 문제 점화식 정리  '` + 신규 항목 1개)으로 `test/ai_recommendation_aaa_test.dart`의 중복 방지 테스트를 단독 재실행하여 **`00:01 +1: All tests passed!`**(종료 코드 `0`)를 확인하고, `flutter analyze` 재실행(Error 0, Warning 0, 기존 보류 Info 6건)으로 코드 무결성을 재확인하였다.
- **재사용 검증 의의 및 한계**: Mock 기반 위젯 테스트 환경에서 기존 스킬과 워크플로우가 다른 입력·시작 상태의 사례에도 그대로 재사용 가능함을 입증하였으며, 실제 Gemini API 호출 및 실제 브라우저 환경 검사는 기존과 동일하게 **미실행(확인 불가)**으로 구분 기록하였다. (상세 비교표·AAA 분석·원시 출력·개선 필요 사항은 `skill_reuse_evidence.md` 참조)

---

## 06. 검사 범위 및 한계

1. **Mock 기반 자동 테스트 한계**:
   - 본 보고서의 모든 자동화 테스트(44건)는 `http/testing.dart`의 `MockClient`와 `SharedPreferences.setMockInitialValues`를 사용하여 수행되었다.
   - 실제 Cloudflare Worker 프록시 서버 및 Gemini API 호출 검증과는 명확히 구분되며, **자동 테스트 통과가 실제 네트워크·CORS·LLM 응답 변동성·실기기 브라우저 환경의 모든 정상 동작을 보장하지는 않는다.**
2. **실제 브라우저 수동 검사 미수행 (확인 불가)**:
   - 실제 PC/모바일 웹 브라우저에서 실제 `TEST_TOKEN`으로 AI 추천을 요청하거나, 브라우저 새로고침(F5) 후 `localStorage` 영속성 및 360~375px 시각적 렌더링을 확인한 별도 캡처·증빙이 없으므로 **미수행(확인 불가)**으로 유지한다.
3. **미해결 항목 및 잔존 정적 분석 `Info` 6건 (`deprecated_member_use`)**:
   - `lib/exam_form_page.dart:197`, `lib/main.dart:528, 556, 2525` (`DropdownButtonFormField.value` → `initialValue`, 4건): 동적 상태 바인딩이 필요한 드롭다운에서 기존 동작에 영향을 줄 수 있어 보류
   - `lib/exam_selection_dialog.dart:166, 168` (`Radio.groupValue`/`onChanged` → `RadioGroup`, 2건): 위젯 구조 변경이 기존 다이얼로그 동작·테스트에 영향을 줄 수 있어 보류
   - 기타 1차 검사 참고 사항: `lib/gemini_proxy_service.dart`의 미사용 구버전 `buildExamStudyPrompt()`, `persist()` `try/catch` 부재, 프롬프트 기존 할 일 `.take(10)` 제한 및 띄어쓰기 차이 유사 중복 미감지
4. **제출본 보안 처리 (Cloudflare Worker 엔드포인트 환경변수화 및 로컬 경로 마스킹)**:
   - 제출 복사본의 [`lib/gemini_proxy_service.dart`](./lib/gemini_proxy_service.dart)에서는 개인정보 및 서비스 보호를 위해 개인 Cloudflare Worker 기본 주소를 제거하고, `String.fromEnvironment('STEPUP_PROXY_ENDPOINT', defaultValue: 'https://your-worker-name.your-subdomain.workers.dev/')` 환경변수 주입 방식으로 변경하였다.
   - 본 과제의 자동화 테스트(44건)는 모두 `MockClient`와 Mock `SharedPreferences` 기반으로 동작하므로, **테스트 재현에는 실제 Cloudflare Worker 및 Gemini API 연결이나 인증 토큰(`TEST_TOKEN`)이 필요하지 않다.**
   - 제출 복사본 문서 내 개인 PC 절대 경로는 `<PROJECT_ROOT>` 및 상대 경로로 마스킹하였으며, 실제 실행 명령어·테스트 건수·실패 재현 로그·종료 코드·판정 결과는 원형 그대로 유지하였다.

---

## 07. 제출 파일 및 변경 커밋 링크

### 7.1 GitHub `과제/13주차` 실제 제출 파일 및 역할

`과제/13주차/` 자체를 단일 Flutter 프로젝트 루트 구조로 구성하여, 문서 간 상대 경로와 `flutter test`·`flutter analyze` 실행이 그대로 재현되도록 배치하였다.

| 제출 파일 경로 (`과제/13주차/` 기준) | 역할 |
| :--- | :--- |
| [`README.md`](./README.md) | 13주차 과제 최종 종합 제출 보고서 |
| [`PRD.md`](./PRD.md) | StepUp 요구사항 정의서 및 9장 8개 검사 기준 |
| [`AGENTS.md`](./AGENTS.md) | AI 에이전트 응답·개발·검수 작업 규칙 |
| [`review_before.md`](./review_before.md) | 규칙·스킬 적용 전 1차 기본 검사 기준선 보고서 |
| [`review_after.md`](./review_after.md) | 규칙·스킬 적용 후 2차 검사 및 1차 비교 보고서 |
| [`aaa_test_evidence.md`](./aaa_test_evidence.md) | 대표 AAA 테스트 코드·판정표·실제 터미널 출력 근거 |
| [`skill_reuse_evidence.md`](./skill_reuse_evidence.md) | 새 대화 스킬 재호출·중복 방지 사례 재실행 증빙 보고서 |
| [`task_checklist.md`](./task_checklist.md) | 작업 전후 요구사항·검사 체크리스트 |
| [`.agents/skills/effective-dart/SKILL.md`](./.agents/skills/effective-dart/SKILL.md) | 실제 적용한 Effective Dart 코딩 가이드 스킬 |
| [`.agents/skills/stepup-dev-review/SKILL.md`](./.agents/skills/stepup-dev-review/SKILL.md) | 실제 적용한 7단계 개발·AAA 검수 스킬 |
| [`.agents/workflows/stepup-dev-review.md`](./.agents/workflows/stepup-dev-review.md) | 실제 적용한 7단계 개발·검수 워크플로우 |
| `lib/` (7개 Dart 파일: `main.dart`, `exam_form_page.dart`, `exam_selection_dialog.dart`, `ai_study_recommendation_model.dart`, `ai_study_recommendation_dialog.dart`, `gemini_proxy_service.dart`, `dev_api_test_page.dart`) | StepUp 핵심 구현 소스코드 (제출본 엔드포인트 환경변수화 적용) |
| `test/` (4개 테스트 파일: `ai_recommendation_aaa_test.dart`, `ai_study_recommendation_test.dart`, `gemini_proxy_service_test.dart`, `widget_test.dart`) | 대표 AAA 테스트 7건 및 기존 37건 포함 총 44건 자동화 테스트 |
| `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `.gitignore` | Flutter 테스트·정적 분석 재현용 프로젝트 설정 및 무시 규칙 |

### 7.2 변경 커밋 링크

- **13주차 과제 1차 제출 커밋 (PRD·규칙·스킬·워크플로우·1/2차 검사 보고서·AAA 테스트·스킬 재사용 증빙·소스코드 일괄 반영)**: https://github.com/kingkog22/flutter-study/commit/508b57b98b73499e5ba9249dc276e29f9973f234 (`508b57b`)
- **과제/13주차 제출 폴더 링크**: https://github.com/kingkog22/flutter-study/tree/main/%EA%B3%BC%EC%A0%9C/13%EC%A3%BC%EC%B0%A8
