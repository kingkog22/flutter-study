# AI Agent 응답 및 개발·검수 규칙 (StepUp 기말 프로젝트)

## 1. 기본 응답 규칙

1. 모든 답변은 반드시 `(이해도 n%)` 형식으로 시작한다.
2. `n`은 사용자의 요청을 얼마나 이해했는지를 나타내는 0~100 사이의 정수이다.
   - 예시: `(이해도 96%) 요청하신 요구사항을 확인했습니다.`
3. 이해도가 90% 미만이면 작업을 시작하기 전에 명확한 추가 질문을 한다.
4. 추가 질문에는 사용자가 쉽게 선택할 수 있는 구체적인 선택지(옵션)를 제공한다.
5. 이해도가 90% 이상이면 요청한 작업을 진행한다.
6. 모든 답변은 한국어로 작성한다.

---

## 2. 참조 파일 및 리소스 경로 (메모리 의존 방지)

에이전트는 단기 메모리에만 의존하지 않고, 작업 전후로 아래 프로젝트 공식 문서를 직접 확인하여 지침을 준수해야 한다.

- **제품 요구사항 정의서 (PRD)**: [PRD.md](./PRD.md)
  - 2026 기말 프로젝트 MVP 구현 범위, 제품 원칙, 2027 확장 범위 구분 및 13주차 8개 검사 기준
- **1차 기본 검사 기준선 보고서 (보존 대상)**: [review_before.md](./review_before.md)
  - 규칙·스킬·워크플로우 적용 전 1차 검사 결과 (절대 덮어쓰거나 훼손하지 않고 비교 기준으로 보존)
- **에이전트 행동 및 작업 규칙**: [AGENTS.md](./AGENTS.md)
  - 본 문서의 응답 형식, 개발·보안·검수 원칙
- **Effective Dart 코딩 가이드 스킬**: [.agents/skills/effective-dart/SKILL.md](./.agents/skills/effective-dart/SKILL.md)
  - Dart 명명 규칙, 가독성, `const`/`final` 불변성, 중복 방지, 위젯 분리, Null Safety, `flutter analyze` 검증
- **StepUp 개발 및 검수 워크플로우**:
  - 스킬형 워크플로우: [.agents/skills/stepup-dev-review/SKILL.md](./.agents/skills/stepup-dev-review/SKILL.md)
  - 프로젝트 워크플로우: [.agents/workflows/stepup-dev-review.md](./.agents/workflows/stepup-dev-review.md)

---

## 3. 개발 및 검수 작업 필수 규칙

사용자가 코드 생성, 기능 추가, UI 수정, 오류 수정, 테스트 보완, 기능 검수 등을 요청할 때는 다음 규칙을 의무적으로 적용한다.

1. **사전 PRD 및 기존 구현 상태 확인**: 모든 개발·검수 작업 전에 [PRD.md](./PRD.md), [review_before.md](./review_before.md), 그리고 `lib/`·`test/`의 기존 구현 상태를 반드시 확인한다.
2. **Effective Dart 스킬 준수**: Dart 및 Flutter 코드를 작성·수정·리팩토링할 때 [.agents/skills/effective-dart/SKILL.md](./.agents/skills/effective-dart/SKILL.md)의 지침을 철저히 적용한다.
3. **StepUp 개발 검수 스킬 및 워크플로우 적용**: 모든 개발·검수 작업은 [.agents/skills/stepup-dev-review/SKILL.md](./.agents/skills/stepup-dev-review/SKILL.md) 및 [.agents/workflows/stepup-dev-review.md](./.agents/workflows/stepup-dev-review.md)의 7단계 절차에 따라 수행한다.
4. **요구사항 체크리스트 파일 작성**: 작업 착수 전 요청된 모든 요구사항과 `PRD.md` 기반 검사 기준을 체크리스트로 작성하여 별도의 Markdown 파일로 저장한다. (AI 메모리 의존 금지)
5. **기존 기능 및 사용자 저장 데이터 보호**: 이미 정상 동작하는 시험 관리, AI 추천, 공부 항목 CRUD, 전체 보기/필터, 타이머, 공부 기록 기능과 `SharedPreferences` 로컬 저장 키 구조(`stepup_exams_v2`, `stepup_tasks_v2`, `stepup_sessions_v1`, `stepup_pinned_exam_id`, `stepup_timer_<examId>`)를 훼손하지 않는다. 기존 1차 검사 기록인 [review_before.md](./review_before.md)도 보존한다.
6. **불필요한 기능 추가 및 전체 코드 재작성 금지**: 요청하지 않은 부가 기능(2027년 확장 계획 등)을 임의로 추가하지 않으며, 정상 작동하는 기존 코드를 근거 없이 전면 재작성하지 않는다. 최소한의 정확한 변경 범위를 유지한다.
7. **실제 코드와 PRD 비교 검증**: 작업 완료 후 최초 요구사항 체크리스트, [PRD.md](./PRD.md), Effective Dart 규칙을 실제 소스코드 라인과 1:1로 비교하여 검증한다. (스킬이 로드되었다는 이유만으로 검증 완료 처리 금지)
8. **실제 실행 근거 기반 테스트 기록**: 코드 수정 및 검수 시 `flutter analyze`와 `flutter test`를 실제로 실행하고, 그 실행 결과를 근거로 검증 보고서 Markdown 파일에 기록한다. 오류나 누락이 발견되면 수정 후 동일 조건으로 재검증한다.
9. **Mock 테스트와 실제 API·브라우저 검사 구분**: 단위·위젯·통합 테스트(Mock HTTP 클라이언트, Mock `SharedPreferences`, 고정 JSON) 결과와 실제 Cloudflare Worker 프록시 + Gemini API 호출 및 실제 웹 브라우저 실행 검사를 명확히 구분하여 기록한다.
10. **민감 정보 노출 금지**: Gemini API 키, `TEST_TOKEN`, 인증 토큰, 개인 비밀값 등 민감한 정보는 클라이언트 소스코드, 테스트 코드, Markdown 문서, 로그, Git 커밋에 절대 하드코딩하거나 노출하지 않는다.
11. **미실행 검사 허위 통과 금지**: 실제로 실행하지 않은 테스트, 확인하지 못한 API 통신 또는 브라우저 동작을 통과했다고 기록하거나 보고하지 않는다. 미실행·확인 불가 항목으로 별도 명시한다.
12. **미확인 문제 단정 금지**: 실제 실행이나 재현 근거 없이 추측만으로 확인되지 않은 문제를 실제 발생한 오류로 단정하지 않는다. 가능성/위험 사항과 재현 확인된 실제 오류를 명확히 구분한다.
13. **명시적 실행 트리거**: 사용자가 `/stepup-dev-review` 슬래시 커맨드를 입력하거나 `'검수 실행'` 키워드를 입력하면 `stepup-dev-review` 워크플로우를 명시적으로 즉시 실행한다.
