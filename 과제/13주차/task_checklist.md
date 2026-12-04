# StepUp 2차 검사 및 AAA 테스트 작업 체크리스트 (`task_checklist.md`)

> **적용 워크플로우**: `stepup-dev-review` (7단계 절차)  
> **기준 문서**: [PRD.md](./PRD.md) (9장 8개 검사 기준), [review_before.md](./review_before.md) (보존 대상), [AGENTS.md](./AGENTS.md)  
> **적용 스킬**: [.agents/skills/effective-dart/SKILL.md](./.agents/skills/effective-dart/SKILL.md), [.agents/skills/stepup-dev-review/SKILL.md](./.agents/skills/stepup-dev-review/SKILL.md)  
> **대상 프로젝트**: `<PROJECT_ROOT>/step_up`

---

## 1. PRD 9장 8개 검사 기준별 점검 체크리스트

| 번호 | 검사 기준 항목 | 1차 판정 (`review_before.md`) | 2차 검사 확인 내용 | 검사 방법 | 수정 수행 여부 | 2차 판정 | 완료 |
| :---: | :--- | :---: | :--- | :--- | :---: | :---: | :---: |
| **1** | 시험 정보의 AI 요청 반영 여부 | 충족 | 선택 시험 정보 프롬프트 전달 및 미등록 차단 회귀 확인 | 코드 대조 + 단위·위젯 테스트 | 유지 (회귀 통과) | **충족** (Mock/코드) | [x] |
| **2** | 단원별 이해도의 AI 추천 반영 여부 | 부분 충족 | 이해도별 학습 방식 지시(`어려움`/`보통`/`잘 알고 있음`) 프롬프트 보완 | 코드 수정 + AAA 단위 테스트 | **수정 완료** (`ai_study_recommendation_model.dart`) | **부분 충족** (코드·프롬프트 충족 / 실 API 응답 미확인) | [x] |
| **3** | 구체적인 공부 항목과 예상 소요 시간 제공 여부 | 부분 충족 | 유효 시간 정규화 및 파서 동작 회귀 확인 | 코드 대조 + 단위 테스트 | 유지 (회귀 통과) | **부분 충족** (파서·정규화 충족 / 실 API 품질 미확인) | [x] |
| **4** | 사용자에 의한 추천 항목 개별 선택 가능 여부 | 부분 충족 | 360px·375px 초과 배지 오버플로 수정 전 재현 → 수정 후 동일 조건 재검사 | 수정 전/후 위젯 테스트 | **재현 후 수정 완료** (`ai_study_recommendation_dialog.dart`) | **충족** (Mock 위젯 기준 / 실 브라우저 확인 권장) | [x] |
| **5** | 선택한 항목만 공부 목록에 등록되는지 여부 | 부분 충족 | 대표 AAA 위젯 테스트로 실제 `StepUpApp` 3개 중 2개 선택 등록·미선택 제외·기존 유지·과목 연결 검증 | Mock HTTP + Mock `SharedPreferences` 대표 AAA 위젯 테스트 | **DI 최소 지원 + 대표 테스트 추가** (`main.dart`, `ai_recommendation_aaa_test.dart`) | **충족** (Mock 위젯 기준) | [x] |
| **6** | 중복 공부 항목 등록 방지 여부 | 부분 충족 | 실제 `StepUpApp` 등록 흐름에서 기존 항목 중복 차단 및 신규 항목 등록 검증 | AAA 위젯 테스트 | **테스트 추가** (`ai_recommendation_aaa_test.dart`) | **충족** (Mock 위젯 기준) | [x] |
| **7** | AI 응답 오류 처리 여부 | 부분 충족 | HTTP 401 실패 후 메모리 토큰 고착 재현 → `clear()` 및 재인증 안내 최소 수정 후 재검사 | 수정 전/후 위젯 테스트 | **재현 후 최소 수정 완료** (`ai_study_recommendation_dialog.dart`) | **부분 충족** (Mock 오류·401 충족 / 실 네트워크 미확인) | [x] |
| **8** | 등록된 공부 항목의 로컬 저장 및 유지 여부 | 부분 충족 | AI 추천 항목 `SharedPreferences`(`stepup_tasks_v2`) 저장 및 앱 재로딩 유지 검증 | 별도 AAA 위젯 테스트 | **별도 테스트 추가** (`ai_recommendation_aaa_test.dart`) | **부분 충족** (Mock 재로딩 충족 / 실 브라우저 미확인) | [x] |

---

## 2. 추가 점검 및 품질 보완 체크리스트

- [x] **정적 분석 `info` 14건 안전 범위 정리**:
  - 단순 문법 개선 8건(`curly_braces_in_flow_control_structures` 4건, `unnecessary_brace_in_string_interps` 4건) 수정 완료 → **`flutter analyze` 14건 → 6건**
  - `deprecated_member_use` 6건(`DropdownButtonFormField.value` 4건, `Radio.groupValue`/`onChanged` 2건)은 기존 동적 바인딩 동작 영향 위험으로 보류 및 별도 기록 완료
- [x] **수정 전 재현 테스트 선실행(Baseline Reproduction)**:
  - 360px 오버플로(50px, 232px), 375px 오버플로(35px, 217px), HTTP 401 토큰 미초기화(`invalid_mock_token` 잔존) 실제 재현 확인 후 수정 및 동일 조건 재검사 통과
- [x] **대표 AAA 테스트 구현 및 실행 근거 확보**:
  - [test/ai_recommendation_aaa_test.dart](./test/ai_recommendation_aaa_test.dart) 작성 및 `flutter test` 전체 44개 통과 확인
- [x] **기존 기능·테스트·문서 보존 확인**:
  - 기존 37개 테스트 무수정·전원 통과, `PRD.md`·`review_before.md`·`../stepup_prd` 무수정, `SharedPreferences` 키 구조 보존, 실제 API 키/토큰 미노출, Git 미실행
- [x] **최종 산출물 작성 완료**:
  - [task_checklist.md](./task_checklist.md), [review_after.md](./review_after.md), [aaa_test_evidence.md](./aaa_test_evidence.md)
