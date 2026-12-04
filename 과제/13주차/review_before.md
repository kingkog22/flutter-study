# StepUp 1차 기능 검사 보고서 (`review_before.md`)

> **검사 구분**: `AGENTS.md`, 스킬, 워크플로우 적용 전 기본 검사 (13주차 과제 1차 검사)  
> **검사 일시**: 2026-12-03  
> **대상 프로젝트**: `step_up` (`<PROJECT_ROOT>/step_up`)

---

## 1. 검사 목적 및 대상

### 1.1 검사 목적
실제 기말 프로젝트 `step_up`에 구현된 핵심 기능이 프로젝트 루트의 `PRD.md` 요구사항과 검사 기준을 충족하는지 소스코드 대조, 정적 분석(`flutter analyze`), 자동화 테스트(`flutter test`) 실행을 통해 객관적으로 점검하고, 개선이 필요한 결함·공백·미확인 사항을 기록한다.

### 1.2 검사 대상
- **핵심 기능**: **AI 맞춤형 공부 계획 추천 및 선택·저장 기능** (`PRD.md` 9장 기준)
- **검사 기준 (8개 항목)**:
  1. 시험 정보의 AI 요청 반영 여부
  2. 단원별 이해도의 AI 추천 반영 여부
  3. 구체적인 공부 항목과 예상 소요 시간 제공 여부
  4. 사용자에 의한 추천 항목 개별 선택 가능 여부
  5. 선택한 항목만 공부 목록에 등록되는지 여부
  6. 중복 공부 항목 등록 방지 여부
  7. AI 응답 오류 처리 여부
  8. 등록된 공부 항목의 로컬 저장 및 유지 여부

---

## 2. 검사 환경 및 적용된 자료

- **프로젝트 루트**: `<PROJECT_ROOT>/step_up`
- **적용된 기준 자료**: `PRD.md` (프로젝트 루트)
- **미적용 자료 (1차 검사 조건)**: `AGENTS.md`, 커스텀 스킬(`effective-dart`), 워크플로우(`stepup-dev-review`) 미적용 상태
- **점검 대상 소스코드**:
  - `lib/main.dart`
  - `lib/exam_form_page.dart`
  - `lib/ai_study_recommendation_model.dart`
  - `lib/ai_study_recommendation_dialog.dart`
  - `lib/gemini_proxy_service.dart`
- **점검 대상 테스트 코드**:
  - `test/ai_study_recommendation_test.dart` (단위 테스트 8건)
  - `test/gemini_proxy_service_test.dart` (MockClient 단위 테스트 9건)
  - `test/widget_test.dart` (Mock SharedPreferences 위젯 테스트 20건)
- **실행 검증 구분**:
  - **정적 분석 및 자동화 테스트**: `flutter analyze`, `flutter test` 실제 실행 완료
  - **Mock 기반 검증 vs 실제 Gemini API 검증**: 자동화 테스트는 모두 Mock HTTP 클라이언트·Mock `SharedPreferences`·고정 JSON 샘플 기반으로 수행됨. **실제 Cloudflare Worker 프록시 및 Gemini API 실시간 호출과 실제 웹 브라우저 실행 테스트는 이번 1차 검사에서 수행하지 않음.**

---

## 3. 8가지 요구사항별 검사 결과와 근거

> **판정 기준**: `충족` / `부분 충족` / `미충족` / `확인 불가`

| 번호 | 검사 기준 항목 | 판정 | Mock/코드 검증 | 실제 API/브라우저 검증 |
| :---: | :--- | :---: | :---: | :---: |
| 1 | 시험 정보의 AI 요청 반영 여부 | **충족** | 코드·단위/위젯 테스트 확인 | 미실행 (확인 불가) |
| 2 | 단원별 이해도의 AI 추천 반영 여부 | **부분 충족** | 프롬프트 전달 확인 / 세부 지시 누락 | 미실행 (확인 불가) |
| 3 | 구체적인 공부 항목과 예상 소요 시간 제공 여부 | **부분 충족** | 정규화·파서 확인 / 구체성·개수 검증 부재 | 미실행 (확인 불가) |
| 4 | 사용자에 의한 추천 항목 개별 선택 가능 여부 | **부분 충족** | 데스크톱 위젯 테스트 확인 / 좁은 화면 위험 | 미실행 (확인 불가) |
| 5 | 선택한 항목만 공부 목록에 등록되는지 여부 | **부분 충족** | 코드 구현 확인 / E2E 등록 테스트 공백 | 미실행 (확인 불가) |
| 6 | 중복 공부 항목 등록 방지 여부 | **부분 충족** | 파싱 단위 테스트 확인 / 등록 단계 테스트 공백 | 미실행 (확인 불가) |
| 7 | AI 응답 오류 처리 여부 | **부분 충족** | Mock 오류·정제 확인 / 401 재시도 UX 결함 | 미실행 (확인 불가) |
| 8 | 등록된 공부 항목의 로컬 저장 및 유지 여부 | **부분 충족** | `persist`/`loadData` 구현 확인 / 전용 테스트 누락 | 미실행 (확인 불가) |

---

### 항목 1. 시험 정보의 AI 요청 반영 여부 — **[충족]**
- **코드 근거**:
  - `lib/main.dart:608-616`: 현재 선택된 시험(`selectedExam`)이 없으면 `'먼저 시험을 등록해 주세요.'` 스낵바를 표시하고 즉시 반환하여 API 호출을 차단함.
  - `lib/main.dart:671-679`: 현재 선택된 시험 객체(`exam`), `daysUntil(exam.examDate)`, 해당 시험의 기존 할 일 제목 목록(`currentTitles`)을 `AiStudyRecommendation.buildStructuredExamPrompt()`에 전달함.
  - `lib/ai_study_recommendation_model.dart:268-283`: 과목명(`exam.subject`), 목표 학점(`exam.grade`), 시험 날짜(`exam.examDate`), 남은 일수(`D-N`/`D-DAY`/`D+N`), 하루 공부 가능 시간(`exam.dailyStudyMinutes`)을 모두 프롬프트에 포함함.
- **테스트 근거 (Mock/단위·위젯)**:
  - `test/ai_study_recommendation_test.dart:21-39`: 프롬프트에 과목명, 목표 학점, D-day, 하루 가능 시간이 포함됨을 검증 (통과).
  - `test/widget_test.dart:202-224`, `593-719`: 시험 0개 시 안내 표시, 1개/2개 이상 시 현재 선택된 과목으로 인증 화면 진입 검증 (통과).
- **비고 (개선 참고)**:
  - `lib/main.dart:1576-1584`: 전체 보기(`isAllView == true`) 모드에서는 `AI 추천받기` 버튼이 숨겨지며, 개별 보기에서만 호출 가능함.
  - `lib/gemini_proxy_service.dart:317-354`: 실제 추천 흐름에서 사용하지 않는 구버전 `buildExamStudyPrompt()` 헬퍼가 남아 있어 코드가 이원화되어 있음.

### 항목 2. 단원별 이해도의 AI 추천 반영 여부 — **[부분 충족]**
- **코드 근거**:
  - `lib/ai_study_recommendation_model.dart:285-294`: `exam.chapters`의 모든 단원명(`c.name`)과 이해도(`c.level`: `어려움`/`보통`/`잘 알고 있음`)를 프롬프트에 나열함.
  - `lib/ai_study_recommendation_model.dart:305`: `"단원별 이해도(어려움 > 보통 > 잘 알고 있음)를 종합적으로 분석하세요."` 지시 포함.
  - `lib/ai_study_recommendation_dialog.dart:401-501, 612-638`: AI가 반환한 종합 학습 전략(`generalStrategy`), 단원별 맞춤 공략 팁(`chapterTips`), 항목별 단원명과 추천 이유(`reason`)를 화면에 표시함.
- **테스트 근거 (Mock/단위)**:
  - `test/ai_study_recommendation_test.dart:21-81`: 프롬프트 내 단원·이해도 문자열 포함 및 Mock JSON 파싱 검증 (통과).
- **미충족/개선 필요 사유**:
  - **PRD 5장 핵심 규칙의 프롬프트 반영 부족**: `PRD.md` 5장은 *"이해도가 낮은 단원은 기초 개념·예제 중심, 높은 단원은 응용·실전 연습 중심으로 제안한다"*고 명시하나, `lib/ai_study_recommendation_model.dart:304-310`에는 이해도별 구체적 학습 유형(기초 개념·예제 vs 응용·실전 연습) 지시가 누락되어 있음.
  - **실제 AI 응답 반영 품질 미확인**: 실제 Gemini API 호출을 수행하지 않아, 이해도 차이에 따라 실제 응답 내용이 다르게 생성되는지 확인 불가.

### 항목 3. 구체적인 공부 항목과 예상 소요 시간 제공 여부 — **[부분 충족]**
- **코드 근거**:
  - `lib/ai_study_recommendation_model.dart:43-79`: `AiRecommendedTask.fromJson()`이 빈 제목을 `FormatException`으로 거부하고, `normalizeMinutes()`로 임의의 숫자를 유효 시간 단위(`[15, 30, 45, 60, 90, 120]`) 중 가장 가까운 값으로 자동 정규화함. 추천 이유가 비어 있으면 `'단원 이해도 기반 추천'`으로 보정함.
  - `lib/ai_study_recommendation_model.dart:306, 308`: 프롬프트에 추상적 문구 금지, 3~5개 항목 구성, 유효 시간 단위 사용 원칙 명시.
  - `lib/ai_study_recommendation_dialog.dart:586-638`: 각 추천 카드에 제목, 예상 소요 시간 배지(`N분`), 관련 단원, 추천 이유 표시.
- **테스트 근거 (Mock/단위)**:
  - `test/ai_study_recommendation_test.dart:41-122`: 정상/코드블록 JSON 파싱 및 8개 경계값 시간 정규화 검증 (통과).
- **미충족/개선 필요 사유**:
  - **파서 검증 한계**: 3~5개 개수 제한 및 추상적 문구("개념 공부하기", "복습하기" 등) 필터링은 프롬프트에만 의존하며 코드/파서 레벨에서 검증하지 않음.
  - **실제 AI 출력 품질 미확인**: 실제 Gemini API 응답에서 구체성과 시간 단위가 안정적으로 준수되는지는 실 API 미호출로 확인 불가.

### 항목 4. 사용자에 의한 추천 항목 개별 선택 가능 여부 — **[부분 충족]**
- **코드 근거**:
  - `lib/ai_study_recommendation_dialog.dart:122-136, 504-647`: 각 추천 항목 카드에 `Checkbox` 및 카드 전체 탭(`InkWell`) 기반 개별 선택·해제 기능과 상단 `전체 선택`/`전체 해제` 토글 구현.
  - `lib/ai_study_recommendation_dialog.dart:701-742`: 하단에 `선택 N개 · 총 M분`, `(하루 가능: X분)` 및 초과 시 `하루 공부 가능 시간 초과` 안내 배지 실시간 표시.
- **테스트 근거 (Mock/위젯)**:
  - `test/widget_test.dart:226-314`: 데스크톱 크기(`1200x900`)에서 초기 초과 배지, 전체 해제, 개별 항목 선택 시 개수·총 시간·초과 상태 갱신 검증 (통과).
- **미충족/개선 필요 사유**:
  - **좁은 모바일 화면 오버플로 위험**: `lib/ai_study_recommendation_dialog.dart:701-742` 하단 요약 영역이 `Wrap`이 아닌 `Row` + `Spacer()`로 구성되어 있어, `선택 N개 · 총 M분` + `(하루 가능: N분)` + `하루 공부 가능 시간 초과` 배지가 한 줄에 모두 표시될 때 360~375px 모바일 화면에서 `RenderFlex overflow`가 발생할 위험이 있음. (기존 375px 테스트 `test/widget_test.dart:453-508`는 오류 화면만 검증했고, 성공 결과 + 초과 배지 상태의 좁은 화면 검증 테스트가 없음.)

### 항목 5. 선택한 항목만 공부 목록에 등록되는지 여부 — **[부분 충족]**
- **코드 근거**:
  - `lib/ai_study_recommendation_dialog.dart:761-766`: `_selectedCount == 0`이면 추가 버튼을 비활성화(`onPressed: null`)하고, 클릭 시 `_tasks.where((t) => t.isSelected).toList()`만 반환함. 닫기 버튼(`L200`, `L749`)은 `null` 반환.
  - `lib/main.dart:696-729`: `selectedTasks != null && selectedTasks.isNotEmpty`인 경우에만 `StudyTask`로 등록하며, 요청 중 선택 과목이 바뀌었으면(`selectedExamId != targetExamId`) 반영을 차단함.
- **테스트 근거 (Mock/위젯)**:
  - `test/widget_test.dart:365-451`: 다이얼로그에서 반환된 `returnedTasks` 리스트 길이가 1개인지 확인 (통과).
- **미충족/개선 필요 사유 (중요 테스트 공백)**:
  - **실제 홈 공부 목록 등록 통합 테스트 부재**: `test/widget_test.dart:365-451`은 테스트 제목에 *"홈 화면 공부 목록 및 SharedPreferences에 정상 등록"*이라고 명시되어 있으나, 실제 코드는 `StepUpApp`을 실행하지 않고 별도 `MaterialApp`에서 `AiStudyRecommendationDialog`만 열어 반환값(`returnedTasks`) 1개만 검증하고 종료함.
  - 또한 복수 항목 중 **일부만 선택·일부 해제했을 때 선택한 항목만 `HomePage.tasks`에 등록되고 해제한 항목은 등록되지 않는지** 검증하는 E2E 위젯 테스트가 없음.
  - `lib/main.dart:116`에서 `proxyService`가 내부 고정 생성(`final GeminiProxyService proxyService = GeminiProxyService();`)되어 있어 `StepUpApp` 레벨에서 Mock HTTP 클라이언트를 주입해 전체 추천→선택→등록 흐름을 테스트하기 어려운 구조임.

### 항목 6. 중복 공부 항목 등록 방지 여부 — **[부분 충족]**
- **코드 근거**:
  - **1차 (프롬프트)**: `lib/ai_study_recommendation_model.dart:296-302`에서 기존 할 일 최대 10개(`.take(10)`)를 중복 추천 금지 목록으로 전달.
  - **2차 (파싱 필터링)**: `lib/ai_study_recommendation_model.dart:236-248`에서 `existingTaskTitles`와 이번 추천 목록 내 중복을 `trim().toLowerCase()` 기준으로 제거.
  - **3차 (최종 등록 방어)**: `lib/main.dart:709-713`에서 동일 시험(`t.examId == targetExamId`) 내 `title.trim().toLowerCase()` 일치 여부를 재검사해 중복 추가를 차단하고, 모두 중복이면 안내 스낵바(`L746`) 표시.
- **테스트 근거 (Mock/단위)**:
  - `test/ai_study_recommendation_test.dart:124-145`: 파싱 단계에서 기존 목록 중복 및 응답 내 중복 자동 필터링 검증 (통과).
- **미충족/개선 필요 사유**:
  - **등록 단계(`lib/main.dart:709-727`) 테스트 미검증**: `test/widget_test.dart:365-451`은 `main.dart`의 중복 검사 로직과 스낵바 분기를 실제로 실행하지 않음.
  - **프롬프트 전달 10개 제한**: `existingTaskTitles.take(10)`(`lib/ai_study_recommendation_model.dart:298`)으로 인해 기존 항목이 11개 이상이면 AI가 기존 항목을 다시 추천할 수 있으며, 만약 추천 항목 전체가 기존 항목과 중복되면 파서(`L255-257`)가 `FormatException`을 던져 일반 오류 화면으로 빠짐.
  - **표기 차이 중복 한계**: 공백·대소문자만 정규화하므로 띄어쓰기 차이(`"세마포어 정리"` vs `"세마포어정리"`) 등 유사 중복은 차단하지 못함.

### 항목 7. AI 응답 오류 처리 여부 — **[부분 충족]**
- **코드 근거**:
  - `lib/gemini_proxy_service.dart:164-314`: 빈 프롬프트, 토큰 미설정, 타임아웃(90초), 네트워크 오류, HTTP 400/401/429/524/5xx, 비정상 JSON 및 빈 답변을 `GeminiProxyException`으로 매핑함.
  - `lib/ai_study_recommendation_model.dart:113-204`: 1차 `jsonDecode` 실패 시 `sanitizeJson()`으로 문자열 내부 미이스케이프 제어 문자(개행/탭 등)를 이스케이프 후 2차 파싱을 수행함.
  - `lib/ai_study_recommendation_dialog.dart:78-119, 241-295, 664-697`: 파싱 실패 및 예외 시 `proxyService.removeCache(widget.prompt)` 호출, 원시 JSON·예외 스택 대신 짧은 한국어 오류 안내 표시, `SingleChildScrollView`로 375x450 화면 오버플로 방지, `닫기`·`다시 시도` 버튼 제공.
- **테스트 근거 (Mock/단위·위젯)**:
  - `test/gemini_proxy_service_test.dart:11-279, 306-340`: 빈 프롬프트/토큰 미설정/HTTP 400·401·429·503·524/빈 답변/`removeCache` 단위 테스트 (통과).
  - `test/ai_study_recommendation_test.dart:147-225`: 비정상 JSON `FormatException` 및 제어 문자 정제 파싱 단위 테스트 (통과).
  - `test/widget_test.dart:453-508`: 375x450 뷰포트 오류 UI, 원시 오류 비노출, 버튼 표시, 오버플로 없음 검증 (통과).
- **미충족/개선 필요 사유**:
  - **401 인증 실패 시 복구 불가 UX 결함**: 잘못된 `TEST_TOKEN`을 입력해 401 오류가 발생한 뒤 `다시 시도` 버튼(`lib/ai_study_recommendation_dialog.dart:683-685`)을 눌러도 토큰이 초기화되지 않고 기존 잘못된 토큰으로 그대로 재요청됨. 또한 앱 UI 어디에서도 `MemoryTokenProvider.clear()`를 호출하거나 토큰을 재설정하는 경로가 없어, 사용자가 페이지를 새로고침해야만 토큰을 다시 입력할 수 있음.
  - **캐시 저장 시점의 구조적 취약점**: `lib/gemini_proxy_service.dart:211`에서 HTTP 200 수신 즉시 파싱 검증 전에 응답을 `_cache`에 저장하고, `AiStudyRecommendationDialog`가 파싱 실패 시 사후적으로 `removeCache()`를 호출하는 구조임.
  - **실제 다이얼로그-프록시 오류 연동 위젯 테스트 부재**: `test/widget_test.dart:453-508`은 `initialErrorMessage`를 직접 주입해 UI만 확인했으며, `AiStudyRecommendationDialog`가 실제 `GeminiProxyService`(MockClient) 오류를 받아 캐시 삭제 및 `다시 시도` 후 성공 전환하는 흐름은 테스트되지 않음.
  - **실제 프록시/Gemini 통신 오류 미확인**: 실제 네트워크 환경의 CORS, Cloudflare 524 타임아웃, 실 응답 파싱 오류는 미실행.

### 항목 8. 등록된 공부 항목의 로컬 저장 및 유지 여부 — **[부분 충족]**
- **코드 근거**:
  - `lib/main.dart:206, 716-732`: AI 추천 항목 등록 시 `newId()`(마이크로초 + 단조 증가 시퀀스 카운터)로 고유 ID를 부여하고 `await persist()` 호출.
  - `lib/main.dart:402-416`: `persist()`가 `SharedPreferences`의 `stepup_tasks_v2` 키에 `tasks` 목록을 JSON 인코딩하여 저장.
  - `lib/main.dart:312-358`: `loadData()`가 `stepup_tasks_v2`를 복원하며, 혹시 중복 ID가 있더라도 데이터를 유실하지 않고 새 ID로 치유(`healedTask`) 후 재저장함.
- **테스트 근거 (Mock/위젯)**:
  - 일반 할 일·진행률·타이머의 `SharedPreferences` 저장 및 재로딩 테스트(`test/widget_test.dart:891-1220`)는 Mock 환경에서 통과.
- **미충족/개선 필요 사유**:
  - **AI 추천 항목 저장·재로딩 전용 테스트 누락**: `test/widget_test.dart:365-451`은 테스트 이름과 달리 `SharedPreferences`의 `stepup_tasks_v2` 저장 결과 확인 및 앱 재로딩 검증 코드가 전혀 없음.
  - **`persist()` 저장 실패 예외 처리 부재**: `lib/main.dart:402-416`에 `try/catch`가 없어 브라우저 저장소 용량 초과나 접근 차단 시 예외 처리 및 사용자 안내가 없음.
  - **실제 브라우저 영속성 미확인**: 실제 웹 브라우저(`localStorage`) 환경에서 새로고침 후 유지 여부는 미실행.

---

## 4. `flutter analyze` 실행 결과

- **실행 명령**: `flutter analyze`
- **종료 코드**: `1` (실행 시간: `4.9s`)
- **요약**: **Error 0건, Warning 0건, Info 14건** (총 14개 정적 분석 권장 사항)

| 규칙명 | 수준 | 건수 | 위치 |
| :--- | :---: | :---: | :--- |
| `deprecated_member_use` (`FormField.value` → `initialValue`) | info | 4 | `lib/exam_form_page.dart:197`, `lib/main.dart:525`, `lib/main.dart:553`, `lib/main.dart:2519` |
| `deprecated_member_use` (`Radio.groupValue`/`onChanged` → `RadioGroup`) | info | 2 | `lib/exam_selection_dialog.dart:166`, `lib/exam_selection_dialog.dart:168` |
| `curly_braces_in_flow_control_structures` | info | 4 | `lib/exam_form_page.dart:298`, `lib/main.dart:1014`, `lib/main.dart:1164`, `lib/main.dart:1182` |
| `unnecessary_brace_in_string_interps` | info | 4 | `lib/main.dart:776` (col 26, 32, 48), `lib/main.dart:785` (col 40) |

---

## 5. `flutter test` 실행 결과

- **실행 명령**: `flutter test`
- **종료 코드**: `0` (실행 시간: 약 `12s`)
- **요약**: **총 37개 테스트 전체 통과 (`+37: All tests passed!`)**

| 테스트 파일 | 테스트 수 | 결과 | 검증 성격 |
| :--- | :---: | :---: | :--- |
| `test/ai_study_recommendation_test.dart` | 8 | 통과 | 단위 테스트 (고정 문자열/JSON) |
| `test/gemini_proxy_service_test.dart` | 9 | 통과 | 단위 테스트 (`MockClient` 기반) |
| `test/widget_test.dart` | 20 | 통과 | 위젯 테스트 (`SharedPreferences.setMockInitialValues` 및 `initialRecommendation`/`initialErrorMessage` 주입 기반) |

> **주의**: 37개 테스트가 모두 통과했으나, **실제 Gemini API 호출 검증은 0건**이며 `test/widget_test.dart:365-451`은 테스트 이름에 명시된 "홈 화면 공부 목록 등록·`SharedPreferences` 저장·기존 항목 유지·중복 방지"를 실제로 검증하지 않는 공백이 존재한다.

---

## 6. 발견된 문제 및 개선 필요 사항

### 6.1 기능 및 UX 결함
1. **401 인증 오류 후 토큰 재입력 불가 (`lib/ai_study_recommendation_dialog.dart:683-685`, `lib/main.dart:619-667`)**
   - 잘못된 `TEST_TOKEN` 입력 시 `MemoryTokenProvider`에 오입력 토큰이 유지되어, `다시 시도`를 눌러도 401이 반복되며 토큰을 재입력할 UI 경로가 없음.
2. **모바일 좁은 화면(360~375px) 하단 초과 배지 오버플로 위험 (`lib/ai_study_recommendation_dialog.dart:701-742`)**
   - 선택 개수·총 시간·하루 가능 시간·초과 배지가 단일 `Row` + `Spacer`에 배치되어 있어 작은 뷰포트에서 `isExceeded == true`일 때 가로 오버플로 위험 존재.

### 6.2 PRD 준수 및 코드 구조 개선 사항
3. **단원 이해도별 학습 방식 프롬프트 지시 미흡 (`lib/ai_study_recommendation_model.dart:304-310`)**
   - `PRD.md` 5장의 *"이해도가 낮은 단원은 기초 개념·예제 중심, 높은 단원은 응용·실전 연습 중심"* 규칙이 프롬프트에 명시되어 있지 않음.
4. **파싱 실패 응답의 캐시 관리 구조 (`lib/gemini_proxy_service.dart:211`, `lib/ai_study_recommendation_dialog.dart:87`)**
   - 응답 수신 직후 캐시에 저장했다가 호출 측에서 사후 삭제하는 구조로, 파싱 검증 이후 캐싱하도록 개선 여지 있음.
5. **미사용 프롬프트 헬퍼 잔존 (`lib/gemini_proxy_service.dart:317-354`)**
   - 실제 추천에 사용되지 않는 `buildExamStudyPrompt()`가 남아 있어 유지보수 혼선 소지 있음.
6. **기존 할 일 10개 초과 시 프롬프트 누락 및 전체 중복 시 오류 처리 (`lib/ai_study_recommendation_model.dart:255-257, 298`)**
   - `.take(10)` 제한 및 전체 중복 시 일반 오류(`FormatException`) 전환 구조 개선 검토 필요.
7. **`persist()` 저장 예외 처리 누락 (`lib/main.dart:402-416`)**
   - 로컬 저장 실패 시 `try/catch` 및 사용자 안내 부재.

### 6.3 테스트 공백
8. **AI 추천 선택 → 홈 등록 → 중복 방지 → `SharedPreferences` 저장·재로딩 E2E 위젯 테스트 누락 (`test/widget_test.dart:365-451`)**
   - 테스트 제목과 실제 assertion 범위가 불일치함. `StepUpApp`에 `GeminiProxyService` 주입을 지원하면 Mock HTTP 기반 E2E 테스트로 보완 가능.
9. **모바일 좁은 화면 성공 결과 + 하루 가능 시간 초과 상태 위젯 테스트 누락**
10. **다이얼로그 내 `GeminiProxyService` 오류 → 캐시 제거 → `다시 시도` 성공 전환 위젯 테스트 누락**

### 6.4 정적 분석 권장 사항 (기존 14건)
11. `flutter analyze` `info` 14건 (`deprecated_member_use` 6건, `curly_braces_in_flow_control_structures` 4건, `unnecessary_brace_in_string_interps` 4건) 미해결 상태.

---

## 7. 확인하지 못한 항목

아래 항목은 이번 1차 검사에서 실제로 실행하지 않았으므로 **통과 처리하지 않고 확인 불가(미실행)**로 남긴다.

1. **실제 Cloudflare Worker 프록시 + Gemini API 실통신 검증**
   - 실제 `TEST_TOKEN` 인증, 실제 LLM 응답 품질(단원별 이해도 반영도, 구체적 항목 생성, 유효 시간 준수 여부), 실제 JSON 제어 문자·비정형 응답 빈도, CORS 및 524 타임아웃 동작
2. **실제 웹 브라우저(PC/모바일 Safari·Chrome) 런타임 검증**
   - `SharedPreferences`(`localStorage`) 페이지 새로고침 후 데이터 유지, 실제 360~375px 모바일 기기에서 AI 추천 성공 결과 + 시간 초과 배지 렌더링 및 스크롤 UX

---

## 8. 종합 검사 결과

- **8개 기준 판정 집계**: **충족 1건 / 부분 충족 7건 / 미충족 0건 / 실 API·브라우저 영역 확인 불가**
- **자동화 도구 결과**: `flutter analyze` — Error 0, Warning 0, **Info 14건** / `flutter test` — **37개 전원 통과 (Mock 기반)**
- **종합 의견**:
  AI 맞춤형 공부 계획 추천 및 선택·저장 기능의 핵심 아키텍처와 방어 로직(프롬프트 생성, 제어 문자 정제 파서, 개별/전체 선택 UI, 중복 방지, 로컬 저장)은 전반적으로 잘 구현되어 있으며 Mock 단위·위젯 테스트 37개가 모두 통과한다.  
  그러나 이번 1차 검사 결과, **① 401 인증 오류 시 토큰 재입력 불가 UX 결함, ② 모바일 좁은 화면 하단 초과 배지 오버플로 위험, ③ PRD 5장의 단원 이해도별 학습 방식(기초·예제 vs 응용·실전) 프롬프트 지시 누락, ④ AI 추천 등록·중복 방지·로컬 저장의 실제 E2E 위젯 테스트 공백(테스트명과 실제 검증 불일치), ⑤ `flutter analyze` 14건 잔존, ⑥ 실제 Gemini API/브라우저 미검증** 등 구체적인 개선 및 보완 과제가 확인되었다.
