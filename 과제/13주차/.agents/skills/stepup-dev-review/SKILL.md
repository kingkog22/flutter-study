---
name: stepup-dev-review
description: >-
  Systematic 7-step development, AAA testing, and review workflow for the
  StepUp Flutter project. Activate this skill whenever the user requests code
  generation, feature additions, UI modifications, bug fixes, test authoring,
  or PRD-based review (including /stepup-dev-review or '검수 실행'), ensuring
  PRD checklist tracking, review_before.md preservation, Effective Dart compliance,
  AAA test verification, and honest result reporting.
---

# StepUp 개발 및 검수 워크플로우 스킬 (`stepup-dev-review`)

이 스킬은 실제 기말 프로젝트 `step_up`에서 코드 생성, 기능 추가, UI 수정, 오류 수정, 테스트 작성 및 기능 검수를 체계적으로 수행하고 검증하기 위한 7단계 표준 작업 절차(SOP)입니다.

- **연계 프로젝트 워크플로우**: [stepup-dev-review.md](../../workflows/stepup-dev-review.md)
- **적용 대상 문서**: [PRD.md](../../../PRD.md), [AGENTS.md](../../../AGENTS.md), [review_before.md](../../../review_before.md)
- **연계 코딩 스킬**: [effective-dart](../effective-dart/SKILL.md)

---

## 워크플로우 전체 흐름 요약

```text
[1. 요청 분석] ──(이해도 90% 이상)──> [2. 요구사항·검사 기준 기록] ──> [3. 개발·검수 지침 확인]
        │                                  (PRD 기준 + review_before 보존)      (PRD, AGENTS, Effective Dart)
   (< 90% 질문)                                                                           │
        ▼                                                                                 ▼
 [추가 질문 및 선택지]                                                     [4. 코드 구현 및 AAA 테스트 설계]
                                                                                          │
                                                                                          ▼
 [7. 결과 기록 & 보고] <──(동일 조건 재검사 통과)── [6. 테스트 및 재검증] <── [5. 구현 결과 검수]
  (적용 스킬·AAA·커밋 링크)                         (analyze/test·미실행 구분)    (재현 근거·코드 대조)
```

---

## 1단계: 요청 분석 (Request Analysis)

- **목표**: 사용자의 요청 의도와 작업 범위를 명확히 파악하고 모호한 지점을 사전에 해소합니다.
- **세부 절차**:
  1. 사용자의 요청을 분석하여 작업 이해도(0~100%)를 산출합니다.
  2. [AGENTS.md](../../../AGENTS.md) 규칙에 따라 모든 답변을 `(이해도 n%)` 형식으로 시작하고 한국어로 작성합니다.
  3. **이해도가 90% 미만인 경우**: 작업을 시작하지 않고 선택지(옵션)를 포함한 명확한 추가 질문을 진행합니다.
  4. **이해도가 90% 이상인 경우**: 핵심 목표와 작업 제한 사항을 정리한 뒤 2단계로 이동합니다.

---

## 2단계: 요구사항 및 검사 기준 기록 (Requirement & Criteria Recording)

- **목표**: `PRD.md` 기반 검사 기준과 사용자 요청사항을 문서화하여 누락을 원천 방지하고, 1차 검사 기준선(`review_before.md`)을 보존합니다.
- **세부 절차**:
  1. 작업 전 [PRD.md](../../../PRD.md)의 요구사항 및 9장 검사 기준(8개 항목)을 확인합니다.
  2. 첫 번째 검사 결과인 [review_before.md](../../../review_before.md)를 확인하여 기존 발견 사항과 비교 기준을 파악하며, **`review_before.md`는 절대 수정하거나 덮어쓰지 않고 보존**합니다.
  3. AI 메모리에만 의존하지 않고 별도의 체크리스트 Markdown 파일(또는 작업 결과 문서의 체크리스트 섹션)에 기능·UI·테스트·제약 조건을 검증 가능한 항목(`[ ]`)으로 기록합니다.

---

## 3단계: 개발·검수 지침 확인 (Guidelines Check)

- **목표**: 실제 기말 프로젝트의 설계 원칙, 보안 규칙, 코딩 컨벤션을 작업 전 재확인합니다.
- **세부 절차**:
  1. **[PRD.md](../../../PRD.md) 확인**: 2026 기말 프로젝트 MVP 구현 범위, 실제 데이터(`SharedPreferences` 및 Cloudflare Worker 프록시 + Gemini API) 운영 기준, 2027년 확장 계획(미구현 구분)을 확인합니다.
  2. **[AGENTS.md](../../../AGENTS.md) 확인**: 기존 기능·로컬 저장 키(`stepup_*`) 보호, 불필요한 기능 추가·전체 재작성 금지, API 키·`TEST_TOKEN` 등 민감 정보 노출 금지, 미확인 문제 단정 금지 원칙을 확인합니다.
  3. **[effective-dart](../effective-dart/SKILL.md) 스킬 확인**: 명명 규칙, 후행 쉼표, `if` 중괄호, 불필요한 문자열 보간 중괄호 제거, `const`/`final` 불변성, 중복 방지, 위젯 분리, Null Safety(`!` 금지) 원칙을 확인합니다.

---

## 4단계: 코드 구현 및 AAA 테스트 설계 (Implementation & AAA Test Design)

- **목표**: 기록된 요구사항 범위 내에서 최소한으로 정확하게 코드를 수정하고, 테스트 범위와 방식을 명확히 설계합니다.
- **세부 절차**:
  1. **최소 변경 및 기존 데이터 보호**: 체크리스트 범위 내 코드만 수정하며, 기존 정상 기능과 로컬 저장 데이터를 훼손하거나 전체 코드를 임의로 재작성하지 않습니다.
  2. **테스트 범위 구분 및 방식 선택 이유 기록**:
     - **단위 테스트(Unit Test)**: 모델 파싱, JSON 정제, 시간 정규화, 프롬프트 생성, HTTP 오류 매핑 등 순수 로직 검증
     - **위젯 테스트(Widget Test)**: 다이얼로그 렌더링, 체크박스 토글, 반응형 오버플로, UI 상태 전환 검증
     - **통합 테스트(Integration / E2E Test)**: `StepUpApp` 전체 흐름(AI 추천 요청 → 선택 → 홈 공부 목록 등록 → 중복 방지 → `SharedPreferences` 저장 및 재로딩) 검증
     - 각 테스트 케이스마다 **왜 해당 테스트 방식(단위/위젯/통합, Mock vs 실환경)을 선택했는지 이유**를 명시합니다.
  3. **AAA (Arrange, Act, Assert) 방식 적용**:
     - **Arrange (준비 상태)**: 테스트 대상 시험·기존 공부 항목·Mock 응답·뷰포트 등 초기 조건 설정
     - **Act (실행 행동)**: 버튼 탭, 항목 선택/해제, 추가 확정, 앱 재로딩 등 사용자 행동 실행
     - **Assert (기대 결과 검증)**: 등록된 항목 목록, 미선택 항목 제외 여부, 저장소 상태, 예외 없음 검증

### 13주차 이론 과제 대표 검사 사례 (AAA 기준 예시)
- **대표 검사 사례**: **`AI 추천 공부 항목 중 사용자가 선택한 항목만 실제 공부 목록에 등록되는지 확인`**
- **테스트 방식 및 선택 이유**:
  - **방식**: Mock HTTP 클라이언트 + Mock `SharedPreferences` 기반 **위젯/통합 테스트**
  - **선택 이유**: 실제 외부 Gemini API 비용·비결정성을 배제하면서도, `HomePage` → `AiStudyRecommendationDialog` → `StudyTask` 목록 반영 → `SharedPreferences` 저장까지 이어지는 실제 사용자 선택·등록 흐름을 결정론적이고 반복 가능하게 검증하기 위함
- **AAA 설계**:
  - **Arrange (준비 상태)**: 등록된 시험 1개와 기존 공부 항목 1개가 로드된 `StepUpApp` 준비, Mock AI 응답에 추천 항목 2개(A, B) 구성
  - **Act (실행 행동)**: `AI 추천받기` 실행 후 추천 다이얼로그에서 항목 B의 선택을 해제하고 항목 A만 선택한 상태로 `선택한 항목 추가하기` 버튼 클릭
  - **Assert (기대 결과)**: 기존 공부 항목은 유지되고, 선택한 항목 A만 현재 시험의 공부 목록과 `SharedPreferences`(`stepup_tasks_v2`)에 등록되며, 선택 해제한 항목 B는 등록되지 않음

---

## 5단계: 구현 결과 검수 (Implementation Review)

- **목표**: 실제 소스코드와 PRD·체크리스트·Effective Dart 규칙을 1:1로 비교하고, 발견된 문제의 재현 근거를 명확히 확인합니다.
- **세부 절차**:
  1. 2단계 체크리스트 및 `PRD.md` 검사 기준과 실제 수정된 소스코드를 파일명·라인 번호 단위로 대조합니다.
  2. Effective Dart 스킬 규칙(`const`/`final`, Null Safety, 린트 규칙, 위젯 분리)이 실제 코드에 반영되었는지 육안으로 확인합니다. (스킬이 로드되었다는 이유만으로 검증 완료 처리 금지)
  3. **오류 및 개선 사항 재현 근거 확인**:
     - 문제가 발견되면 정확한 파일명, 코드 위치, 실행 조건 또는 실패 로그 등 **재현 근거**를 확인하여 기록합니다.
     - 실제 실행이나 코드상 확정 근거가 없는 추측성 항목은 **실제 발생한 오류로 단정하지 않고** "위험/확인 필요"로 구분합니다.

---

## 6단계: 테스트 및 재검증 (Testing & Re-verification)

- **목표**: 정적 분석과 테스트를 실제 실행하고, 결함 수정 시 동일 조건으로 재검사하여 무결성을 입증합니다.
- **세부 절차**:
  1. **정적 분석 실행**:
     ```powershell
     flutter analyze
     ```
  2. **자동화 테스트 실행**:
     ```powershell
     flutter test
     ```
  3. **동일 조건 재검사 루프**: 오류, 테스트 실패, 요구사항 누락이 발견되면 4단계로 돌아가 수정한 뒤 **동일한 조건(동일 테스트 케이스·뷰포트·명령)**으로 5~6단계를 재실행합니다.
  4. **Mock 테스트 vs 실제 API·브라우저 검사 구분**:
     - `MockClient` / `SharedPreferences.setMockInitialValues` 기반 자동화 테스트 결과와 실제 Cloudflare Worker + Gemini API 호출 및 실제 브라우저 실행 결과를 명확히 구분합니다.
     - 실행하지 못한 테스트나 확인 불가 항목은 절대 통과로 기록하지 않고 별도로 분리 기록합니다.

---

## 7단계: 결과 기록 및 보고 (Record Results & Reporting)

- **목표**: 검사·수정·재검증 결과를 Markdown 보고서(예: `review_after.md` 등)로 영구 저장하고 최종 보고합니다.
- **세부 절차**:
  1. 기존 1차 검사 결과인 [review_before.md](../../../review_before.md)는 그대로 보존하고, 새 검증 결과 Markdown 파일에 다음 항목을 반드시 기록합니다:
     - **적용한 규칙·스킬·워크플로우 경로**: `./AGENTS.md`, `./.agents/skills/effective-dart/SKILL.md`, `./.agents/skills/stepup-dev-review/SKILL.md`, `./.agents/workflows/stepup-dev-review.md`
     - **요구사항별 검사 및 구현 판정**: 충족 / 부분 충족 / 미충족 / 확인 불가 + 코드 근거
     - **테스트 설계 및 AAA 실행 기록표**: 테스트 구분(단위/위젯/통합), 선택 이유, 준비 상태(Arrange), 실행 행동(Act), 기대 결과(Expected), 실제 결과(Actual), 최종 판정
     - **오류·개선 사항 재현 근거 및 수정 후 동일 조건 재검사 결과**
     - **`flutter analyze` 및 `flutter test` 실제 실행 결과**
     - **미실행 검사 및 확인 불가 항목** (실제 Gemini API 호출, 실제 브라우저 영속성 등 미실행 시 명시)
     - **변경 파일 목록 및 추후 제출용 변경 커밋 링크 기록란** (예: `- 변경 커밋 링크: (추후 Git 커밋/푸시 후 기록)`)
  2. 모든 필수 검증이 실제 실행을 통해 확인된 경우에만 작업 완료를 보고합니다.
