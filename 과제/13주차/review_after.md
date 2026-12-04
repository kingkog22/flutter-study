# StepUp 2차 기능 검사 보고서 (`review_after.md`)

> **검사 구분**: `AGENTS.md`, `effective-dart` 스킬, `stepup-dev-review` 워크플로우 적용 후 2차 검사 (13주차 과제 STEP 08)  
> **검사 일시**: 2026-12-03  
> **대상 프로젝트**: `step_up` (`<PROJECT_ROOT>/step_up`)  
> **비교 기준선**: [review_before.md](./review_before.md) (원본 보존)

---

## 1. 적용한 규칙·스킬·워크플로우 경로

- **작업 규칙**: [AGENTS.md](./AGENTS.md)
- **제품 요구사항 정의서**: [PRD.md](./PRD.md)
- **코딩 가이드 스킬**: [.agents/skills/effective-dart/SKILL.md](./.agents/skills/effective-dart/SKILL.md)
- **개발·검수 스킬**: [.agents/skills/stepup-dev-review/SKILL.md](./.agents/skills/stepup-dev-review/SKILL.md)
- **개발·검수 워크플로우**: [.agents/workflows/stepup-dev-review.md](./.agents/workflows/stepup-dev-review.md)
- **작업 체크리스트**: [task_checklist.md](./task_checklist.md)
- **AAA 테스트 실행 근거**: [aaa_test_evidence.md](./aaa_test_evidence.md)

### 수행한 워크플로우 7단계
1. **요청 분석**: 작업 목적·범위·제한 사항 확인 및 이해도 판단
2. **요구사항 및 검사 기준 기록**: `PRD.md` 9장 8개 기준과 `review_before.md`를 바탕으로 `task_checklist.md` 작성 (`review_before.md` 원형 보존)
3. **개발·검수 지침 확인**: `PRD.md`, `AGENTS.md`, `effective-dart` 스킬 및 데이터·보안 보호 원칙 확인
4. **재현 테스트 선실행 → 최소 범위 수정 및 AAA 테스트 구현**: 수정 전 재현 테스트로 실제 결함(360/375px 오버플로, 401 토큰 고착) 확인 후 최소 수정 및 대표 AAA 테스트 포함 7개 테스트 추가
5. **구현 결과 검수**: 수정된 소스코드와 PRD·체크리스트·Effective Dart 규칙 1:1 대조
6. **테스트 및 재검증**: `flutter analyze`, `flutter test` 전체 실행 및 수정 전후 동일 조건 재검사
7. **결과 기록 및 보고**: `task_checklist.md`, `review_after.md`, `aaa_test_evidence.md` 저장

---

## 2. PRD 8개 검사 기준별 1차·2차 판정 비교

| 번호 | 검사 기준 항목 | 1차 판정 (`review_before.md`) | 2차 판정 (`review_after.md`) | 변경 사유 및 검증 근거 (Mock vs 실환경 구분) |
| :---: | :--- | :---: | :---: | :--- |
| **1** | 시험 정보의 AI 요청 반영 여부 | 충족 | **충족** (Mock/코드) | 기존 미등록 차단 및 프롬프트 전달 유지, 회귀 테스트 통과. 실 API 전송은 미실행(확인 불가) |
| **2** | 단원별 이해도의 AI 추천 반영 여부 | 부분 충족 | **부분 충족** (코드 개선 / 실 API 미확인) | `lib/ai_study_recommendation_model.dart:306-308`에 `어려움`(기초 개념·예제), `보통`(핵심 복습·유형별 문제), `잘 알고 있음`(응용·실전 연습) 지시 보완 및 AAA 단위 테스트 통과. 단, 실제 Gemini 모델 응답 품질은 실 API 미호출로 확인 불가 |
| **3** | 구체적인 공부 항목과 예상 소요 시간 제공 여부 | 부분 충족 | **부분 충족** (파서 충족 / 실 API 미확인) | 유효 시간 정규화(`15/30/45/60/90/120`분) 및 파서 단위 테스트 통과 유지. 실제 Gemini 출력의 구체성·개수 준수는 실 API 미호출로 확인 불가 |
| **4** | 사용자에 의한 추천 항목 개별 선택 가능 여부 | 부분 충족 | **충족** (Mock 위젯 기준) | 360px/375px `하루 공부 가능 시간 초과` 배지 오버플로를 실제 재현(2곳) 후 `Wrap` 레이아웃으로 수정(`lib/ai_study_recommendation_dialog.dart:513-563, 729-789`), 동일 조건 재검사에서 오버플로 0건 통과. 실 브라우저 시각 확인은 추가 수동 검사 권장 |
| **5** | 선택한 항목만 공부 목록에 등록되는지 여부 | 부분 충족 | **충족** (Mock 위젯 기준) | `StepUpApp`/`HomePage` 선택적 `proxyService` 주입 지원(`lib/main.dart:16-36, 96-119`) 후 **대표 AAA 위젯 테스트**에서 추천 3개 중 2개 선택 → 실제 공부 목록 2개 추가, 미선택 1개 미추가, 기존 항목 유지, `examId` 과목 연결까지 전체 검증 통과 |
| **6** | 중복 공부 항목 등록 방지 여부 | 부분 충족 | **충족** (Mock 위젯 기준) | 실제 `StepUpApp` 등록 흐름 AAA 위젯 테스트 추가로 대소문자·공백 무시 중복 차단 및 기존 항목 유지 검증 통과 (유사 의미 중복 및 프롬프트 `.take(10)` 제한은 설계 특성으로 참고 유지) |
| **7** | AI 응답 오류 처리 여부 | 부분 충족 | **부분 충족** (401 개선 / 실 네트워크 미확인) | HTTP 401 실패 시 잘못된 메모리 토큰 잔존 결함을 실제 재현 후 `MemoryTokenProvider.clear()` 및 `토큰 다시 입력` 버튼 안내로 최소 수정(`lib/ai_study_recommendation_dialog.dart:105-123, 705-723`), 동일 조건 재검사 통과. 실제 Cloudflare Worker/Gemini 네트워크 오류는 미실행 |
| **8** | 등록된 공부 항목의 로컬 저장 및 유지 여부 | 부분 충족 | **부분 충족** (Mock 재로딩 충족 / 실 브라우저 미확인) | 별도 AAA 위젯 테스트로 AI 추천 항목 2개 등록 후 `stepup_tasks_v2` 저장 및 앱 재로딩(`StepUpApp` 재마운트) 후 기존+신규 3개 유실·ID 중복 없음 검증 통과. 실제 웹 브라우저 `localStorage` 새로고침은 수동 검사 필요 |

---

## 3. 수정한 파일 및 변경 사유

| 파일 경로 | 변경 내용 | 변경 이유 |
| :--- | :--- | :--- |
| `lib/ai_study_recommendation_model.dart` | `buildStructuredExamPrompt()`에 단원 이해도별 학습 방식(`어려움`: 기초 개념과 예제 중심, `보통`: 핵심 개념 복습과 유형별 문제 중심, `잘 알고 있음`: 응용 및 실전 연습 중심) 3줄 추가 | PRD 5장 및 1차 검사(항목 2)의 프롬프트 지시 누락 보완 |
| `lib/ai_study_recommendation_dialog.dart` | ① 헤더 바(`L513-L563`) 및 하단 요약 바(`L729-L789`)의 `Row`+`Spacer`를 `Wrap`으로 변경<br>② HTTP 401(`GeminiProxyErrorType.unauthorized`) 시 `MemoryTokenProvider.clear()` 호출 및 `토큰 다시 입력` 버튼 안내 추가(`L105-L123, L705-L723`) | ① 360px(50px/232px) 및 375px(35px/217px) 실제 재현 오버플로 해결<br>② 401 실패 후 잘못된 메모리 토큰 고착 재현 결함 최소 수정 (기존 인증 구조 유지) |
| `lib/main.dart` | ① `StepUpApp`·`HomePage`에 선택적 `GeminiProxyService? proxyService` 파라미터 추가 (기본값 `null` → 기존 동작 100% 유지)<br>② 단순 문법 린트 7건 정리(`$m`, `$sec`, `$remM` 불필요 중괄호 제거 4건, `if` 중괄호 블록 3건) | ① 실제 앱 흐름 기반 대표 AAA 위젯 테스트 실행 지원<br>② 기존 동작에 무영향인 Effective Dart 단순 문법 준수 |
| `lib/exam_form_page.dart` | `L297-L304` 단일 `if` 문 중괄호 블록 추가 (단순 문법 린트 1건) | 기존 동작에 무영향인 Effective Dart 단순 문법 준수 |
| `test/ai_recommendation_aaa_test.dart` | 신규 AAA 테스트 파일 생성 (대표 AAA 테스트 1건, 저장·재로딩 1건, 중복 방지 1건, 이해도 프롬프트 1건, 모바일 360/375px 재검사 2건, HTTP 401 재검사 1건 — 총 7건) | 기존 37개 테스트를 보존하면서 1차 검사의 검증 공백 보완 및 수정 전후 동일 조건 재검증 |

> **보존 확인**: `PRD.md`, `review_before.md`, 기존 테스트 3개 파일(`widget_test.dart`, `ai_study_recommendation_test.dart`, `gemini_proxy_service_test.dart`), `../stepup_prd` 프로젝트는 전혀 수정하지 않았습니다.

---

## 4. `flutter analyze` 실행 결과 (1차 vs 2차 비교)

- **실행 명령**: `flutter analyze`
- **1차 결과**: Error 0, Warning 0, **Info 14건**
- **2차 결과**: Error 0, Warning 0, **Info 6건** (종료 코드 `1`, 실행 시간 `4.7s` — **단순 문법 린트 8건 해소, 신규/수정 코드 이슈 0건**)

### 잔존 `deprecated_member_use` 6건 (보류 및 별도 검토 사유)

| 위치 | 린트 내용 | 보류 사유 (안전 우선 판단) |
| :--- | :--- | :--- |
| `lib/exam_form_page.dart:197`, `lib/main.dart:528, 556, 2525` | `DropdownButtonFormField`의 `value` → `initialValue` 권장 (4건) | Flutter 3.33+에서 `initialValue`는 초기값만 설정하므로, `StudyTimerPage`(`L2525`) 등 외부 상태 변화에 따라 선택값이 동적으로 갱신되는 드롭다운에서 기존 동작을 깨뜨릴 위험이 있어 무리하게 변경하지 않음 |
| `lib/exam_selection_dialog.dart:166, 168` | `Radio`의 `groupValue`/`onChanged` → `RadioGroup` 권장 (2건) | 위젯 트리 구조 변경이 필요하며 기존 `ExamSelectionDialog` 위젯 테스트와 UI 동작에 영향을 줄 수 있어 보류 |

---

## 5. `flutter test` 실행 결과 (1차 vs 2차 비교)

- **실행 명령**: `flutter test`
- **1차 결과**: 총 **37개** 테스트 전원 통과
- **2차 결과**: 총 **44개** 테스트 전원 통과 (`00:10 +44: All tests passed!`, 종료 코드 `0`)

| 테스트 파일 | 테스트 수 | 결과 | 검증 성격 |
| :--- | :---: | :---: | :--- |
| `test/ai_study_recommendation_test.dart` | 8 | 통과 | 단위 테스트 (기존 보존) |
| `test/gemini_proxy_service_test.dart` | 9 | 통과 | 단위 테스트 (`MockClient`, 기존 보존) |
| `test/widget_test.dart` | 20 | 통과 | 위젯 테스트 (기존 20건 무수정 보존) |
| `test/ai_recommendation_aaa_test.dart` | 7 | 통과 | **신규 AAA 위젯·단위 테스트 (대표 사례·저장/재로딩·중복 방지·이해도·360/375px·401)** |

---

## 6. 미실행 검사 및 확인 불가 항목 (실제 브라우저 수동 검사 필요)

아래 항목은 이번 자동화 검사 환경에서 실제로 실행하지 않았으므로 **통과로 기록하지 않고 미실행(확인 불가)**으로 명시한다.

1. **실제 Cloudflare Worker 프록시 + Gemini API 실통신 검증**
   - 실제 `TEST_TOKEN` 입력 후 Gemini 모델이 단원 이해도(`어려움`/`보통`/`잘 알고 있음`) 차이를 실제 추천 문구·난이도에 충실히 반영하는지
   - 실제 AI 응답이 추상적 문구 없이 3~5개의 구체적 항목과 유효 시간을 생성하는지
   - 실제 네트워크 환경에서의 CORS, HTTP 401→토큰 재입력→정상 성공 전환, 429/524 타임아웃 처리 동작
2. **실제 웹 브라우저(PC Chrome / 모바일 Safari 360~375px) 수동 확인**
   - AI 추천 항목 추가 후 브라우저 새로고침(F5) 시 `localStorage`(`SharedPreferences`) 데이터가 정상 유지되는지
   - 실제 모바일 뷰포트에서 `하루 공부 가능 시간 초과` 배지와 추천 카드 스크롤이 시각적으로 깨지지 않는지

---

## 7. 변경 커밋 링크

- **변경 커밋 링크 (테스트 코드 및 제출 자료 반영 커밋)**: https://github.com/kingkog22/flutter-study/commit/508b57b98b73499e5ba9249dc276e29f9973f234 (`508b57b`)
