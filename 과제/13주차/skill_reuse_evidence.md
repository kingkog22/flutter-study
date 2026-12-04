# StepUp 13주차 스킬 재사용 실습 실행 근거 (`skill_reuse_evidence.md`)

> **작성 일시**: 2026-12-05  
> **대상 프로젝트**: `step_up` (`<PROJECT_ROOT>/step_up`)  
> **실습 목적**: 새 대화에서 기존 스킬(`stepup-dev-review`, `effective-dart`)과 워크플로우(`stepup-dev-review.md`)를 재호출하여, 기존 대표 사례와 다른 시작 상태 및 입력을 가진 사례(**중복 공부 항목 등록 방지**)로 재실행하고 재사용 가능성을 검증한다.  
> **테스트 유형 구분**: **Mock 기반 자동화 위젯 테스트 및 로컬 정적 분석** (실제 Gemini API 호출 및 실제 브라우저 수동 검사와 명확히 구분)

---

## 1. 새 대화 실행 맥락과 실제 실행 기록의 구분

본 실습이 새 대화에서 수행되었다는 점은 **사용자 작업 환경에서 확인한 전제**와 **본 세션에서 객관적으로 남긴 실제 실행 기록**을 분리하여 기록한다.

1. **사용자 작업 환경에서 확인한 내용 (세션 전제)**:
   - 기존 1·2차 검사 및 대표 AAA 테스트 문서(`review_before.md`, `review_after.md`, `aaa_test_evidence.md`, `week13_submission.md`, 2026-12-03 작성)와 분리된 **새로운 대화 세션**(2026-12-05, `Conversation ID: b7803639-e468-47d5-b72d-a03d8c3242ab`)에서 사용자가 스킬 재사용 실습을 요청하였다.
   - 이전 대화 이력이나 에이전트 단기 메모리에 의존하지 않고, 프로젝트 루트(`<PROJECT_ROOT>/step_up`)의 기준 문서와 스킬·워크플로우 파일을 처음부터 직접 읽어 적용하였다.
2. **실제 실행 기록으로 입증한 내용 (본 세션 객관적 근거)**:
   - 본 세션에서 기존 결과(`aaa_test_evidence.md`의 2026-12-03 실행 출력)를 복사하지 않고, 대상 중복 방지 테스트를 `--plain-name` 옵션으로 단독 재실행하여 `00:01 +1: All tests passed!` (종료 코드 `0`)를 직접 확인하였다.
   - `stepup-dev-review` 6단계 및 `effective-dart` 7절 지침에 따라 `flutter analyze`도 본 세션에서 새로 실행하여 `6 issues found. (ran in 42.6s)` (Error 0, Warning 0, 기존 보류 `info` 6건, 종료 코드 `1`)를 직접 확인하였다.

---

## 2. 재사용한 스킬·규칙·워크플로우 경로 및 실제 적용 절차

### 2.1 재사용한 문서·스킬·워크플로우 경로
- **작업 규칙**: [`AGENTS.md`](./AGENTS.md)
- **제품 요구사항 정의서**: [`PRD.md`](./PRD.md)
- **1차 기본 검사 기준선 (원형 보존)**: [`review_before.md`](./review_before.md)
- **2차 검사 및 기존 증빙 참조 (원형 보존)**: [`review_after.md`](./review_after.md), [`aaa_test_evidence.md`](./aaa_test_evidence.md)
- **Effective Dart 코딩 가이드 스킬**: [`.agents/skills/effective-dart/SKILL.md`](./.agents/skills/effective-dart/SKILL.md)
- **StepUp 개발·검수 스킬**: [`.agents/skills/stepup-dev-review/SKILL.md`](./.agents/skills/stepup-dev-review/SKILL.md)
- **StepUp 개발·검수 워크플로우**: [`.agents/workflows/stepup-dev-review.md`](./.agents/workflows/stepup-dev-review.md)

### 2.2 실제 적용한 스킬 규칙 및 7단계 절차

| 단계 | `stepup-dev-review` 절차 | 이번 스킬 재사용 실습에서 실제 적용한 내용 |
| :---: | :--- | :--- |
| **1단계** | 요청 분석 | 이해도 98%로 요청 목적(신규 개발이 아닌 스킬 재사용 검증), 대상 사례(중복 차단), 금지 사항(기존 `lib/`·`test/`·기준 문서 무수정, 실제 API 호출·Git 명령 금지)을 확정하고 `(이해도 n%)` 한국어 응답 규칙(`AGENTS.md` 1장)을 준수함 |
| **2단계** | 요구사항 및 검사 기준 기록 | `PRD.md` 9.2장 검사 기준 6번(중복 공부 항목 등록 방지)과 `review_before.md`·`review_after.md` 기준선을 확인하고, 본 문서 2.3절에 검증 체크리스트(`[x]`)를 기록함 (`review_before.md` 원형 보존) |
| **3단계** | 개발·검수 지침 확인 | `AGENTS.md`(기존 기능·`SharedPreferences` 키 보호, Mock vs 실환경 구분, 민감정보 미노출, 미실행 허위 통과 금지, 미확인 문제 단정 금지)와 `effective-dart` 스킬(명명 규칙, `const`/`final`, Null Safety `!` 지양, `flutter analyze` 검증)을 사전 확인함 |
| **4단계** | AAA 테스트 분석 및 설계 확인 | 코드 수정 금지 제한에 따라 신규 구현 대신 기존 [`test/ai_recommendation_aaa_test.dart`](./test/ai_recommendation_aaa_test.dart) (`L272-L358`)의 테스트 유형 선정 이유와 Arrange·Act·Assert 구조를 실제 코드 라인에 근거해 분석·정리함 |
| **5단계** | 구현 결과 검수 (코드·PRD·Effective Dart 대조) | 중복 방지 구현 코드(`lib/ai_study_recommendation_model.dart:236-257, 296-302`, `lib/ai_study_recommendation_dialog.dart:82-86`, `lib/main.dart:675-693, 707-754`)와 테스트 코드(`test/ai_recommendation_aaa_test.dart:272-358`)를 PRD 기준 6번 및 `effective-dart` 규칙과 1:1 대조함 |
| **6단계** | 테스트 및 정적 분석 실제 실행 | 대상 중복 방지 테스트 단독 실행(`flutter test ... --plain-name ... --reporter expanded`)과 `flutter analyze`를 터미널에서 실제 실행하고, Mock 테스트와 실제 API/브라우저 미실행 영역을 명확히 구분함 |
| **7단계** | 결과 기록 및 보고 | 본 `skill_reuse_evidence.md` 작성 후 `week13_submission.md`의 스킬 재사용 섹션(5.4절)과 제출 파일 목록(7.1절)만 최소 범위로 반영함 |

### 2.3 이번 실습 요구사항 및 검사 체크리스트 (`stepup-dev-review` 2단계)
- [x] 프로젝트 루트(`<PROJECT_ROOT>/step_up`) 및 8개 지정 문서 직접 읽기 완료
- [x] `PRD.md` 9.2장 기준 6번(중복 공부 항목 등록 방지) 및 관련 소스코드 1:1 대조 완료
- [x] 기존 대표 사례(선택 등록)와 이번 사례(중복 차단)의 시작 상태·입력·실행 방법·검증 기준 차이 정리 완료
- [x] `test/ai_recommendation_aaa_test.dart` (`L272-L358`) 기준 테스트 유형 선정 이유 및 AAA 구조 정리 완료
- [x] 중복 방지 테스트 실제 터미널 실행 및 통과 확인 (`00:01 +1: All tests passed!`)
- [x] `flutter analyze` 실제 실행 및 기존 상태 유지 확인 (Error 0, Warning 0, Info 6건)
- [x] 제한 사항 준수 확인 (`lib/`, `test/`, `PRD.md`, `AGENTS.md`, 스킬·워크플로우, `review_before.md`, `review_after.md`, `aaa_test_evidence.md` 무수정, 실제 API 호출·Git 작업 미수행)
- [x] `skill_reuse_evidence.md` 작성 및 `week13_submission.md` 지정 섹션 반영 완료

---

## 3. 기존 대표 사례와 이번 사례의 차이

| 비교 항목 | 기존 대표 사례 (`aaa_test_evidence.md`) | 이번 스킬 재사용 사례 (`skill_reuse_evidence.md`) |
| :--- | :--- | :--- |
| **테스트 대상 코드** | `test/ai_recommendation_aaa_test.dart` (`L31-L172`) | `test/ai_recommendation_aaa_test.dart` (`L272-L358`) |
| **검증 목적** | AI 추천 항목 3개 중 사용자가 선택한 2개만 실제 공부 목록에 등록되는지 검증 | 기존 공부 항목과 중복된 AI 추천 항목이 차단되고 신규 항목만 실제 공부 목록에 등록되는지 검증 |
| **핵심 PRD 기준** | `PRD.md` 9.2장 기준 **4번·5번** (개별 선택, 선택 항목만 등록) | `PRD.md` 9.2장 기준 **6번** (중복 공부 항목 등록 방지) |
| **시작 상태 (Arrange — 시험·기존 항목)** | • 시험 **2개** (`운영체제` `exam_os`, `자료구조` `exam_ds`)<br>• 운영체제 단원 3개(`어려움`/`보통`/`잘 알고 있음`), 하루 120분, D-7<br>• 기존 공부 항목 1개: `'교착 상태 4가지 조건 정리'` (`existing_os_1`) | • 시험 **1개** (`알고리즘` `exam_dup`)<br>• 단원 1개(`동적 계획법` `어려움`), 하루 90분, D-5<br>• 기존 공부 항목 1개: `'DP 배낭 문제 점화식 정리'` (`existing_dp_1`) |
| **Mock AI 응답 입력** | 기존 항목과 모두 다른 **신규 추천 항목 3개** (`세마포어...`, `LRU...`, `파일 시스템...`) | **중복 항목 1개**(`'  dp 배낭 문제 점화식 정리  '`, 앞뒤 공백 + 소문자 `dp`) + **신규 항목 1개**(`'LCS 최장 공통 부분 수열 표 작성 예제'`), 총 2개 |
| **실행 행동 (Act)** | `AI 추천받기` 클릭 → 3개 중 3번째 항목을 **사용자가 직접 탭해 선택 해제**(`선택 2개 · 총 75분`) → `'선택한 항목 추가하기 (2개)'` 클릭 → 타 과목(`자료구조`) 탭 전환 | `AI 추천받기` 클릭 → **사용자 수동 선택 해제 없이** 중복 항목이 자동 필터링되어 `'선택한 항목 추가하기 (1개)'`만 표시됨 확인 → `'선택한 항목 추가하기 (1개)'` 클릭 |
| **실행 방법 (터미널 명령)** | 파일 전체 7건 실행 (`flutter test test/ai_recommendation_aaa_test.dart --reporter expanded`) | 대상 중복 방지 테스트 1건 단독 필터 실행 (`flutter test test/ai_recommendation_aaa_test.dart --plain-name "..." --reporter expanded`) |
| **검증 기준 (Assert)** | 스낵바 문구, 기존 1개 유지 + 선택 2개 표시 + 미선택 1개 미표시, `stepup_tasks_v2` 3건 모두 `examId == 'exam_os'`, 타 과목 미혼입 | 다이얼로그 버튼 `'선택한 항목 추가하기 (1개)'` 노출, 홈 화면 기존 항목 1개 유지 + 신규 항목 1개 표시, `stepup_tasks_v2` 총 2건(`savedTasks.length == 2`) |

---

## 4. PRD 관련 요구사항 및 실제 구현 코드 대조 (`stepup-dev-review` 5단계)

### 4.1 관련 `PRD.md` 요구사항
- **2026년 기말 프로젝트 구현 범위** (`PRD.md` 7.1장, `L114`):
  > *"AI 맞춤형 공부 계획 추천 및 사용자 선택형 공부 항목 등록·중복 방지 (`구현됨 — 13주차 핵심 검사 대상`)"*
- **13주차 검사 기준 6번 — 중복 공부 항목 등록 방지 여부** (`PRD.md` 9.2장, `L161`):
  > *"기존 공부 목록과 동일한 제목(대소문자·앞뒤 공백 무시)의 항목이 AI 응답 파싱 단계 및 최종 등록 단계에서 중복 등록되지 않고, 기존 공부 항목이 유지되는지 확인"*

### 4.2 실제 소스코드 1:1 대조 결과
1. **1차 방어 (프롬프트 안내)** — `lib/main.dart:675, 681` 및 `lib/ai_study_recommendation_model.dart:296-302`:
   - 현재 선택된 시험(`targetExamId`)의 기존 공부 항목 제목 목록(`currentTitles`)을 추출해 프롬프트 `[이미 등록되어 있는 공부 항목 (중복 추천 금지)]` 섹션에 최대 10개(`.take(10)`)까지 전달한다.
2. **2차 방어 (AI 응답 파싱 단계 중복 제거)** — `lib/main.dart:692`, `lib/ai_study_recommendation_dialog.dart:82-86`, `lib/ai_study_recommendation_model.dart:236-257`:
   - `AiStudyRecommendationDialog`가 `widget.existingTaskTitles`를 `AiStudyRecommendation.fromRawAnswer()`에 전달한다.
   - `seenTitles = <String>{...existingTaskTitles.map((t) => t.trim().toLowerCase())}`로 정규화 집합을 만들고, `AiRecommendedTask.fromJson()`으로 `trim()`된 제목의 소문자(`lowerTitle`)가 이미 `seenTitles`에 있으면 추천 목록에서 제외한다.
3. **3차 방어 (최종 공부 목록 등록 단계 재검증)** — `lib/main.dart:707-754`:
   - 사용자가 다이얼로그에서 항목을 확정 반환하면, 동일 시험(`t.examId == targetExamId`) 내에서 `t.title.trim().toLowerCase() == item.title.trim().toLowerCase()` 여부를 다시 검사하여 중복이 아닌 항목만 `tasks.add(...)` 및 `await persist()`로 `stepup_tasks_v2`에 저장한다.

- **PRD 기준 6번 코드 대조 판정**: **충족 (Mock 위젯·코드 기준)** — 앞뒤 공백 및 대소문자 차이를 무시하는 중복 차단이 파싱 단계와 최종 등록 단계에 모두 구현되어 있으며, 이번 재실행 테스트에서 실제 `StepUpApp` 흐름을 통해 기존 항목 유지 및 신규 항목 1건 등록이 확인되었다. (단, 3차 방어 분기의 직접 실행 범위 관련 관찰 사항은 9절에 별도 기록)

---

## 5. 테스트 방식 선정 이유

- **선정된 테스트 유형**: **Mock HTTP 클라이언트(`MockClient`) + Mock `SharedPreferences` 기반 위젯 테스트 (`testWidgets`)**
- **선정 이유**:
  1. **단위 테스트만으로는 부족한 이유**: `AiStudyRecommendation.fromRawAnswer()` 단위 테스트(`test/ai_study_recommendation_test.dart`)는 파싱 함수에 `existingTaskTitles`를 직접 넘겼을 때의 반환 리스트만 검증한다. 실제 `HomePage`가 현재 선택된 시험의 기존 공부 목록(`currentTitles`)을 정확히 뽑아 `AiStudyRecommendationDialog`에 넘기는지, 다이얼로그의 추가 버튼 개수(`1개`)가 중복 제거 결과와 일치하는지, 추가 후 홈 화면 UI와 `SharedPreferences`(`stepup_tasks_v2`)에 기존 항목 1개 + 신규 항목 1개 = 총 2개만 남는지까지는 확인하지 못한다.
  2. **위젯 테스트가 적합한 이유**: `StepUpApp(proxyService: mockProxy)`에 `MockClient`와 `SharedPreferences.setMockInitialValues`를 주입한 위젯 테스트는 실제 Gemini API 호출 비용·인증 토큰 노출·LLM 비결정성을 배제하면서도, **기존 공부 항목 로드 → `AI 추천받기` 클릭 → 중복 응답 수신 및 자동 차단 → 다이얼로그 1건 확인·등록 → 홈 화면 및 `stepup_tasks_v2` 저장 검증**까지 실제 앱 흐름 전체를 빠르고 결정론적으로 반복 검증할 수 있다.

---

## 6. AAA (Arrange · Act · Assert) 구조 분석

대상 테스트: [`test/ai_recommendation_aaa_test.dart`](./test/ai_recommendation_aaa_test.dart) (`L272-L358`)  
테스트명: `AAA 테스트: 실제 앱 등록 흐름에서 기존 공부 항목과 중복된 AI 추천 항목이 차단되고 신규 항목만 등록되는지 검증`

### 6.1 Arrange (준비, `L275-L333`)
- 테스트 뷰포트를 `1200x900`, `devicePixelRatio = 1.0`으로 고정하고 `addTearDown`으로 원복 설정하여 테스트 독립성을 보장한다.
- 시험 1개(`exam_dup`: 과목명 `'알고리즘'`, 목표 학점 `'A+'`, 시험일 D-5, 하루 공부 가능 시간 90분, 단원 `'동적 계획법'`/`'어려움'`)와 기존 공부 항목 1개(`existing_dp_1`: `'DP 배낭 문제 점화식 정리'`, 30분, 미완료)를 `SharedPreferences.setMockInitialValues`의 `stepup_exams_v2`, `stepup_tasks_v2`, `stepup_sessions_v1`에 초기화한다.
- `MockClient`가 다음 2개 `recommendedTasks`를 포함한 HTTP 200 JSON을 반환하도록 구성한다:
  1. `'  dp 배낭 문제 점화식 정리  '` (30분 — 기존 항목과 앞뒤 공백·대소문자만 다른 중복 항목)
  2. `'LCS 최장 공통 부분 수열 표 작성 예제'` (45분 — 신규 추천 항목)
- 실제 API 키·실제 토큰 없이 `MemoryTokenProvider('mock_only_token')`으로 `GeminiProxyService`를 생성해 `StepUpApp(proxyService: mockProxy)`를 마운트하고 초기 로드를 완료한다.

### 6.2 Act (실행, `L335-L344`)
- 홈 화면의 `'AI 추천받기'` 버튼을 찾아 스크롤 노출(`ensureVisible`) 후 탭하고 `pumpAndSettle()`로 Mock 응답 수신 및 다이얼로그 렌더링을 완료한다.
- 파싱 단계에서 중복 항목이 자동 제외되어 버튼 텍스트가 `'선택한 항목 추가하기 (1개)'`로 표시되는지 확인한 뒤 해당 버튼을 탭하고 `pumpAndSettle()`로 등록 및 저장을 완료한다.

### 6.3 Assert (검증, `L346-L357`)
- 홈 화면에 기존 항목 `'DP 배낭 문제 점화식 정리'`와 신규 항목 `'LCS 최장 공통 부분 수열 표 작성 예제'`가 각각 1개씩 표시(`findsOneWidget`)되는지 검증한다.
- `SharedPreferences`의 `'stepup_tasks_v2'` 저장 문자열을 디코딩해 `StudyTask` 리스트로 변환한 뒤 `savedTasks.length == 2`인지 검증하여, 중복 항목이 추가되지 않고 기존 1개 + 신규 1개만 저장되었음을 확인한다.

---

## 7. 기대 결과, 실제 결과 및 판정

| 검증 항목 | 기대 결과 (Expected) | 실제 결과 (Actual) | 판정 |
| :--- | :--- | :--- | :---: |
| **중복 방지 AAA 위젯 테스트** (`test/ai_recommendation_aaa_test.dart:272-358`) | • 중복 항목(`'  dp 배낭 문제 점화식 정리  '`) 자동 차단으로 다이얼로그에 `'선택한 항목 추가하기 (1개)'` 표시<br>• 추가 후 홈 화면에 기존 항목 1개 + 신규 항목 1개 표시<br>• `stepup_tasks_v2` 저장 항목 수 `2`건<br>• 테스트 종료 코드 `0` | • 모든 `expect` 단언 통과<br>• 터미널 출력: `00:01 +1: All tests passed!`<br>• 종료 코드 `0` | **통과 (Pass)** |
| **정적 분석 확인** (`flutter analyze`) | • `error` 0건, `warning` 0건<br>• 중복 방지 관련 파일(`lib/ai_study_recommendation_model.dart`, `lib/ai_study_recommendation_dialog.dart`, `test/ai_recommendation_aaa_test.dart`) 린트 이슈 0건 | • `6 issues found. (ran in 42.6s)` (종료 코드 `1`)<br>• Error 0건, Warning 0건, 기존 보류 `deprecated_member_use` Info 6건만 잔존 (`review_after.md`와 동일)<br>• 중복 방지 관련 파일·테스트 파일 이슈 0건 | **기존 기준 유지 (Error/Warning 0)** |
| **실제 Gemini API / 실제 브라우저 중복 방지 검사** | 실제 LLM 응답 및 실제 웹 브라우저 `localStorage`에서 중복 차단·유지 확인 | 본 실습 제한(실제 API 호출 금지, 자동 테스트 환경)에 따라 **미실행** | **확인 불가 (미실행)** |

---

## 8. 실제 실행 명령어 및 터미널 출력

### 8.1 중복 방지 AAA 테스트 단독 실행 (본 세션 신규 실행)
- **실행 위치**: `<PROJECT_ROOT>/step_up`
- **실행 명령어**:
  ```powershell
  flutter test test/ai_recommendation_aaa_test.dart --plain-name "AAA 테스트: 실제 앱 등록 흐름에서 기존 공부 항목과 중복된 AI 추천 항목이 차단되고 신규 항목만 등록되는지 검증" --reporter expanded
  ```
- **종료 코드**: `0`
- **실제 터미널 출력**:
  ```text
  00:00 +0: loading <PROJECT_ROOT>/test/ai_recommendation_aaa_test.dart
  00:00 +0: 13주차 대표 AAA 테스트 및 2차 검사 보완 테스트 AAA 테스트: 실제 앱 등록 흐름에서 기존 공부 항목과 중복된 AI 추천 항목이 차단되고 신규 항목만 등록되는지 검증
  00:01 +1: All tests passed!
  ```

### 8.2 정적 분석 실행 (`stepup-dev-review` 6단계 · `effective-dart` 7절 준수)
- **실행 명령어**:
  ```powershell
  flutter analyze
  ```
- **종료 코드**: `1` (Info 6건 존재로 인한 분석기 종료 코드, Error 0 / Warning 0)
- **실제 터미널 출력**:
  ```text
  Analyzing step_up...                                            

     info - 'value' is deprecated and shouldn't be used. Use initialValue instead. This will set the initial value for the form field. This feature was deprecated after v3.33.0-1.0.pre. Try replacing the use of the deprecated member with the replacement - lib\exam_form_page.dart:197:17 - deprecated_member_use
     info - 'groupValue' is deprecated and shouldn't be used. Use a RadioGroup ancestor to manage group value instead. This feature was deprecated after v3.32.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\exam_selection_dialog.dart:166:31 - deprecated_member_use
     info - 'onChanged' is deprecated and shouldn't be used. Use RadioGroup to handle value change instead. This feature was deprecated after v3.32.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\exam_selection_dialog.dart:168:31 - deprecated_member_use
     info - 'value' is deprecated and shouldn't be used. Use initialValue instead. This will set the initial value for the form field. This feature was deprecated after v3.33.0-1.0.pre. Try replacing the use of the deprecated member with the replacement - lib\main.dart:528:21 - deprecated_member_use
     info - 'value' is deprecated and shouldn't be used. Use initialValue instead. This feature was deprecated after v3.33.0-1.0.pre. Try replacing the use of the deprecated member with the replacement - lib\main.dart:556:21 - deprecated_member_use
     info - 'value' is deprecated and shouldn't be used. Use initialValue instead. This feature was deprecated after v3.33.0-1.0.pre. Try replacing the use of the deprecated member with the replacement - lib\main.dart:2525:27 - deprecated_member_use

  6 issues found. (ran in 42.6s)
  ```

---

## 9. Mock 환경과 실제 환경의 구분

| 구분 | 검증한 범위 (Mock 자동화 테스트) | 검증하지 못한 범위 (실제 환경 — 미실행) |
| :--- | :--- | :--- |
| **네트워크 / AI 응답** | `http/testing.dart`의 `MockClient`가 고정 JSON(중복 1건 + 신규 1건)을 HTTP 200으로 반환하고 `MemoryTokenProvider('mock_only_token')`으로 클라이언트 파이프라인 검증 | 실제 Cloudflare Worker 프록시 통신, 실제 `TEST_TOKEN` 인증, 실제 Gemini LLM이 프롬프트의 `[중복 추천 금지]` 목록을 얼마나 충실히 따르는지 여부 |
| **저장소 / 영속성** | `SharedPreferences.setMockInitialValues` 메모리 저장소의 `stepup_tasks_v2` 기록 개수(`2`건) 검증 | 실제 PC/모바일 웹 브라우저 `localStorage` 저장 및 페이지 새로고침(F5) 후 중복 없이 유지되는지 여부 |
| **중복 판정 한계** | 앞뒤 공백 및 영문 대소문자 차이(`'DP 배낭 문제 점화식 정리'` vs `'  dp 배낭 문제 점화식 정리  '`) 차단 검증 | 실제 LLM이 표현만 약간 바꿔 생성하는 의미적 유사 중복(예: 띄어쓰기 변경, 어순 변경) 대응 여부 |

---

## 10. 스킬 재사용 과정에서 발견한 문제 및 개선 필요 사항

이번 새 대화 재실행 과정에서 기존 스킬·워크플로우 및 대상 테스트 코드를 실제 적용하며 아래 개선 필요 사항을 확인하였다. (이번 실습의 무수정 제한에 따라 기존 스킬·테스트 코드는 변경하지 않고 객관적 관찰 기록으로 남긴다.)

1. **체크리스트 저장 위치 규칙의 문서 간 미세 불일치 (`AGENTS.md` / `workflows` vs `SKILL.md`)**:
   - `AGENTS.md`(`L40`)와 `.agents/workflows/stepup-dev-review.md`(`L48`)는 체크리스트를 *"별도의 Markdown 파일로 저장"*하도록 명시하지만, `.agents/skills/stepup-dev-review/SKILL.md`(`L55`)는 *"별도의 체크리스트 Markdown 파일(또는 작업 결과 문서의 체크리스트 섹션)"*을 허용한다.
   - 이번처럼 결과 파일 생성 범위가 `skill_reuse_evidence.md`로 지정된 재사용 검수 작업에서는 세 문서의 문구를 일치시켜 불필요한 파일 증식을 방지할 필요가 있다.
2. **코드 수정 없는 '검수 전용(Read-Only Verification)' 재사용 분기 미정의**:
   - `stepup-dev-review` 4단계는 '코드 구현 및 AAA 테스트 설계'를 전제로 작성되어 있고, 스킬 내부 예시도 13주차 대표 사례(선택 등록) 1건에 고정되어 있다.
   - 이미 작성된 테스트를 다른 사례로 재실행·검수만 하는 경우 4단계를 '기존 테스트 분석 및 AAA 매핑'으로 전환할 수 있도록 스킬에 **검수 전용 분기**를 명시하면 재사용성이 더욱 명확해진다.
3. **단독 사례 실행(`--plain-name`)과 전체 회귀 테스트(`flutter test`)의 실행 기준 보완 필요**:
   - `stepup-dev-review` 6단계는 `flutter test` 전체 실행만 제시하므로, 단일 사례 재사용 검증 시 `--plain-name` 단독 실행을 기본으로 할지 전체 회귀 실행을 병행할지 기준을 추가하면 실무 적용이 편해진다.
4. **중복 방지 테스트 코드(`test/ai_recommendation_aaa_test.dart:272-358`)에서 관찰된 검증 범위 보완 여지**:
   - **3차 등록 방어 경로 미직접 도달**: `AiStudyRecommendation.fromRawAnswer()`(`lib/ai_study_recommendation_model.dart:236-248`)가 파싱 단계에서 중복 항목을 이미 제거하기 때문에, `lib/main.dart:712-729`의 최종 등록 단계 중복 검사 및 `'선택한 항목이 이미 공부 목록에 등록되어 있습니다.'` 스낵바 분기는 본 테스트 실행 경로에서 직접 호출되지 않는다. 향후 테스트 보완 시 `initialRecommendation` 주입 등으로 3차 방어 경로를 직접 검증하는 케이스를 추가할 수 있다.
   - **Assert 세밀도 및 Effective Dart 체크**: `L346-L356`은 화면 텍스트 2건과 `savedTasks.length == 2`를 검증하지만 스낵바 문구, `examId == 'exam_dup'`, 기존 항목 원본 ID(`existing_dp_1`) 유지 여부는 별도 단언이 없으며, `L351`에 `effective-dart` 스킬 6절이 지양하는 강제 언래핑(`prefs.getString('stepup_tasks_v2')!`)이 포함되어 있다. (테스트 통과 자체에는 문제가 없으나 추후 리팩토링 시 보완 권장)

---

## 11. 변경 파일 및 제출 커밋 링크

- **신규 작성 파일**: [`skill_reuse_evidence.md`](./skill_reuse_evidence.md)
- **부분 수정 파일**: [`README.md`](./README.md) (5.4절 스킬 재사용 실습 결과 및 7.1절 제출 파일 목록만 반영; 원본 파일명 `week13_submission.md`)
- **원형 보존 확인**: `lib/`, `test/`, `PRD.md`, `AGENTS.md`, `.agents/skills/**`, `.agents/workflows/**`, `review_before.md`, `review_after.md`, `aaa_test_evidence.md`, `task_checklist.md` 무수정 유지
- **변경 커밋 링크 (테스트 코드 및 제출 자료 반영 커밋)**: https://github.com/kingkog22/flutter-study/commit/508b57b98b73499e5ba9249dc276e29f9973f234 (`508b57b`)
