---
name: stepup-dev-review
description: >-
  StepUp 실제 기말 프로젝트(step_up)에서 코드 생성, 기능 추가, UI 수정, 오류 수정,
  테스트 보완 및 PRD 기반 검수를 수행하는 7단계 표준 개발·검수 워크플로우.
---

# StepUp 개발 및 검수 워크플로우 (`stepup-dev-review`)

이 워크플로우는 실제 기말 프로젝트 `step_up`의 모든 개발 및 기능 검수 작업을 `PRD.md`와 `AGENTS.md`, `effective-dart` 스킬 기준으로 일관되게 수행·검증하기 위한 7단계 절차입니다.

- **연계 스킬 파일**: [stepup-dev-review/SKILL.md](../skills/stepup-dev-review/SKILL.md)
- **연계 코딩 가이드**: [effective-dart/SKILL.md](../skills/effective-dart/SKILL.md)
- **기준 문서**: [PRD.md](../../PRD.md), [AGENTS.md](../../AGENTS.md), [review_before.md](../../review_before.md)

---

## 전체 작업 순서 (7단계)

```text
1. 요청 분석 (이해도 확인, 90% 미만 시 선택지 포함 추가 질문)
   ↓
2. 요구사항 및 검사 기준 기록 (PRD 기준 확인, review_before.md 보존, 체크리스트 저장)
   ↓
3. 개발·검수 지침 확인 (PRD.md, AGENTS.md, effective-dart 스킬, 보안·데이터 보호)
   ↓
4. 코드 구현 및 AAA 테스트 설계 (최소 범위 수정, 단위/위젯/통합 구분, 선택 이유·AAA 작성)
   ↓
5. 구현 결과 검수 (PRD·체크리스트·Effective Dart 코드 대조, 재현 근거 확인, 미확인 단정 금지)
   ↓
6. 테스트 및 재검증 (flutter analyze·flutter test 실행, 수정 후 동일 조건 재검사, 미실행 구분)
   ↓
7. 결과 기록 및 보고 (AAA 기록, 적용 스킬 경로, 미실행 항목, 제출용 변경 커밋 링크란 저장)
```

---

## 단계별 실행 지침

### 1단계: 요청 분석
- 사용자의 요청을 분석하여 이해도(0~100%)를 판단하고 `(이해도 n%)`로 한국어 답변을 시작합니다.
- 이해도가 90% 미만이면 작업을 중단하고 선택지(옵션)를 포함한 추가 질문을 진행합니다.
- 이해도가 90% 이상이면 작업 목표와 제한 사항을 확정한 뒤 다음 단계로 진행합니다.

### 2단계: 요구사항 및 검사 기준 기록
- 작업 전 [PRD.md](../../PRD.md)의 요구사항과 9장 8개 검사 기준을 확인합니다.
- 1차 기본 검사 결과인 [review_before.md](../../review_before.md)를 비교 기준선으로 확인하며, **절대 수정하거나 덮어쓰지 않고 보존**합니다.
- 요청된 모든 요구사항과 검사 항목을 체크리스트(`[ ]`) 형태로 별도의 Markdown 파일에 저장합니다.

### 3단계: 개발·검수 지침 확인
- [PRD.md](../../PRD.md): 2026 기말 프로젝트 MVP 구현 범위, 실제 데이터(`SharedPreferences` 및 Cloudflare Worker 프록시 + Gemini API) 동작 기준, 2027 확장 계획(미구현 구분) 확인
- [AGENTS.md](../../AGENTS.md): 기존 기능·로컬 저장 키(`stepup_*`) 보호, 불필요한 기능 추가 및 전체 재작성 금지, API 키·`TEST_TOKEN` 등 민감 정보 노출 금지 원칙 확인
- [effective-dart/SKILL.md](../skills/effective-dart/SKILL.md): 명명 규칙, 후행 쉼표, `if` 중괄호, 불필요한 문자열 보간 중괄호 제거, `const`/`final`, 중복 방지, 위젯 분리, Null Safety 준수 확인

### 4단계: 코드 구현 및 AAA 테스트 설계
- 체크리스트에 기록된 요구사항 범위 내에서만 코드를 구현·수정하며, 기존 정상 기능과 사용자 저장 데이터를 보호합니다.
- 테스트 설계 시 **단위(Unit)·위젯(Widget)·통합(Integration)** 검사 범위를 명확히 구분하고, **각 테스트 방식을 선택한 이유**를 기록합니다.
- 모든 검증 테스트는 **AAA(Arrange, Act, Assert)** 구조로 작성합니다:
  - **Arrange (준비 상태)**: 초기 시험/항목 데이터, Mock 응답, 화면 크기 등 전제 조건 구성
  - **Act (실행 행동)**: 버튼 클릭, 항목 체크/해제, 저장 확정, 재로딩 등 실행 동작 수행
  - **Assert (기대 결과 검증)**: 실제 UI 출력, 목록 상태, 저장소 데이터, 예외 부재 검증
- **13주차 이론 과제 대표 검사 사례**:
  - **검사 항목**: `AI 추천 공부 항목 중 사용자가 선택한 항목만 실제 공부 목록에 등록되는지 확인`
  - **권장 방식**: Mock HTTP + Mock `SharedPreferences` 기반 위젯/통합 테스트 (외부 API 비용·비결정성을 제거하면서 선택→등록→저장 전체 흐름을 반복 검증)
  - **AAA 기준**: (Arrange) 기존 시험·항목 로드 및 추천 2건 준비 → (Act) 1건 선택·1건 해제 후 추가 클릭 → (Assert) 선택한 1건만 공부 목록과 `stepup_tasks_v2`에 등록되고, 해제한 1건은 미등록되며 기존 항목 유지

### 5단계: 구현 결과 검수
- 체크리스트, [PRD.md](../../PRD.md), [effective-dart/SKILL.md](../skills/effective-dart/SKILL.md)의 규칙을 실제 코드 파일·라인과 1:1로 비교합니다.
- 스킬이 발동했다는 이유만으로 검증 완료 처리하지 않습니다.
- 오류 또는 개선 사항을 발견하면 **정확한 재현 근거**(파일명, 라인 번호, 입력 조건, 실패 로그)를 확인합니다.
- 실제 확인되지 않은 문제를 실제 발생한 오류로 단정하지 않고, 확인된 결함과 잠재적 위험을 명확히 구분합니다.

### 6단계: 테스트 및 재검증
- 터미널에서 정적 분석과 테스트를 실제로 실행합니다:
  ```powershell
  flutter analyze
  flutter test
  ```
- 오류나 요구사항 누락이 발견되면 코드를 수정한 뒤 **동일한 조건으로 재검사**합니다.
- **Mock 기반 자동화 테스트**와 **실제 Gemini API 호출 및 실제 브라우저 검사**를 명확히 구분합니다.
- 실행하지 못한 테스트나 확인 불가 항목은 절대 통과로 기록하지 않고 별도로 분리합니다.

### 7단계: 결과 기록 및 보고
- [review_before.md](../../review_before.md)는 원형 그대로 보존하고, 별도의 검증 결과 Markdown 파일(예: `review_after.md` 등)에 아래 필수 항목을 저장합니다:
  1. **적용한 규칙·스킬·워크플로우 경로** (`./AGENTS.md`, `./.agents/skills/effective-dart/SKILL.md`, `./.agents/skills/stepup-dev-review/SKILL.md`, `./.agents/workflows/stepup-dev-review.md`)
  2. **요구사항별 판정 및 코드 근거** (충족 / 부분 충족 / 미충족 / 확인 불가)
  3. **AAA 테스트 기록표** (테스트 구분, 방식 선택 이유, 준비 상태, 실행 행동, 기대 결과, 실제 결과, 판정)
  4. **발견된 오류 재현 근거 및 수정 후 동일 조건 재검사 결과**
  5. **`flutter analyze` 및 `flutter test` 실제 실행 결과**
  6. **미실행 검사 및 확인 불가 항목**
  7. **변경 파일 목록 및 추후 제출용 변경 커밋 링크** (예: `- 변경 커밋 링크: (추후 커밋/푸시 후 기록)`)
- 모든 필수 검증이 완료된 경우에만 최종 작업 완료로 보고합니다.
