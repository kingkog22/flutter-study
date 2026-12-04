---
name: effective-dart
description: >-
  Provides Effective Dart and Flutter coding guidelines for writing, modifying,
  and reviewing Dart code in the StepUp project. Activate this skill whenever
  generating, editing, or refactoring Dart/Flutter source files, widgets, models,
  or services, to ensure proper naming conventions, readability, const/final usage,
  widget decomposition, null safety, and flutter analyze verification.
---

# Effective Dart & Flutter 코딩 가이드 (StepUp)

이 스킬은 StepUp 프로젝트에서 Dart 및 Flutter 소스코드를 작성, 수정, 리팩토링할 때 따라야 하는 공식 가이드라인입니다. 가독성, 유지보수성, 성능 및 런타임 안정성을 극대화하기 위해 아래 원칙을 반드시 준수합니다.

---

## 1. 명명 규칙 (Naming Conventions)

Effective Dart의 일관된 식별자 표기법을 준수합니다.

- **UpperCamelCase**:
  - 클래스(`class`), 열거형(`enum`), 확장(`extension`), 믹스인(`mixin`), 타입 정의(`typedef`)
  - 예: `ExamInfo`, `StudyTask`, `AiStudyRecommendationDialog`
- **lowerCamelCase**:
  - 변수, 함수, 메서드, 클래스 멤버, 매개변수, 명명된 생성자
  - 예: `selectedExamId`, `calculateProgress()`, `dailyStudyMinutes`
  - 상수의 경우에도 SCREAMING_CAPS 대신 lowerCamelCase 권장 (예: `defaultTimeout`, `bluePrimary`)
- **lowercase_with_underscores (snake_case)**:
  - 파일명, 라이브러리명, 디렉터리명
  - 예: `exam_form_page.dart`, `ai_study_recommendation_dialog.dart`
- **Private 멤버 표기**:
  - 라이브러리/클래스 외부로 노출하지 않는 내부 식별자는 접두사 `_`를 사용합니다.
  - 예: `_HomePageState`, `_isLoading`, `_loadAiRecommendation`
- **약어 표기**:
  - 3글자 이상의 약어는 일반 단어처럼 첫 글자만 대문자로 표기합니다.
  - 예: `HttpServer` (O) / `HTTPServer` (X), `JsonDecoder` (O) / `JSONDecoder` (X)
  - 2글자 약어는 소문자/대문자 일관성을 유지합니다 (예: `id`, `io`).
- **Boolean 변수 및 게터**:
  - 상태를 명확히 표현할 수 있도록 긍정형 접두사(`is`, `has`, `can`, `should`)를 사용합니다.
  - 예: `isLoading`, `hasError`, `isAllView`, `isSelected`

---

## 2. 가독성 및 일관성 (Readability & Consistency)

Flutter 선언적 UI와 비즈니스 로직을 누구나 쉽게 이해할 수 있도록 명료하게 작성합니다.

- **후행 쉼표 (Trailing Comma) 필수 사용**:
  - Flutter 위젯 트리, 다중 매개변수 함수, 리스트/맵 컬렉션의 마지막 인자 뒤에 항상 후행 쉼표(`,`)를 추가합니다.
  - Dart 포매터(`dart format`)가 위젯 트리를 세로로 깔끔하게 정렬하여 가독성이 대폭 향상됩니다.
- **제어문 중괄호 블록 사용**:
  - `if`/`else`/`for`/`while` 본문은 가독성과 오류 방지를 위해 중괄호(`{ ... }`)로 감싸는 것을 권장합니다(`curly_braces_in_flow_control_structures` 준수).
- **선언적 컬렉션 문법 활용**:
  - 조건부 위젯 추가 시 `collection-if` 사용:
    ```dart
    if (wide) ...[
      sidebar(),
      Expanded(child: content()),
    ] else ...[
      content(),
    ]
    ```
  - 리스트 변환 시 `collection-for` 또는 `map().toList()`를 깔끔하게 사용합니다.
  - 객체 체이닝 시 캐스케이드 연산자(`..`)를 적절히 활용합니다.
- **문자열 템플릿(String Interpolation)**:
  - 단순 식별자는 `$name` 형태로 작성하며, 불필요한 중괄호(`${name}`)를 피합니다(`unnecessary_brace_in_string_interps` 준수).
  - 표현식이나 연산이 포함될 때만 `${exam.subject}` 형태로 중괄호를 사용합니다.
- **자기 설명적 코드 (Self-explanatory Code)**:
  - 불필요하거나 단순 반복적인 주석을 지양하고, 명확한 변수명과 함수 분리를 통해 코드 자체로 의도가 드러나도록 작성합니다.
  - 복잡한 도메인 규칙이나 우회 처리(Workaround)의 경우에만 그 이유(Why)를 설명하는 주석을 작성합니다.

---

## 3. const와 final의 적절한 사용 (Immutability & Performance)

불변성을 기본으로 설계하여 예기치 않은 사이드 이펙트를 방지하고 Flutter 렌더링 성능을 최적화합니다.

- **`const` 생성자 및 컴파일 타임 상수**:
  - 상태가 변경되지 않는 위젯은 반드시 `const` 생성자로 인스턴스화합니다.
  - 상위 위젯이 리빌드될 때 `const` 위젯은 재생성되지 않아 렌더링 낭비를 줄입니다.
  - 불변 컬렉션 리터럴에도 `const`를 적극 사용합니다 (예: `const [15, 30, 45, 60, 90, 120]`).
- **`final` 우선 사용**:
  - 런타임에 한 번 할당된 후 변경되지 않는 모든 로컬 변수, 매개변수, 클래스 필드는 `final`로 선언합니다.
  - 불변 모델 클래스(`immutable`)의 필드는 모두 `final`로 선언합니다.
- **`var`의 제한적 사용**:
  - 재할당이 반드시 필요한 루프 변수나 로컬 상태에만 `var`를 사용합니다.
  - 명시적 타입 선언과 `var` 중 타입 추론으로 충분히 의도가 드러날 때는 `final`을 우선시합니다 (예: `final exams = <ExamInfo>[];`).
  - 불명확한 `dynamic` 사용은 절대 지양합니다.

---

## 4. 불필요한 중복 코드 방지 (DRY & Modularity)

코드 중복을 방지하여 유지보수성과 확장성을 높입니다.

- **UI 스타일 및 컴포넌트 재사용**:
  - 반복되는 색상(`navy`, `blue`), 텍스트 스타일, 카드 패널 데코레이션은 공통 상수나 헬퍼 위젯(`panel()`)으로 추출하여 재사용합니다.
  - 버튼 스타일, 테두리 반경(BorderRadius), 여백(Padding) 등을 일관되게 정의합니다.
- **로직 모듈화**:
  - 데이터 파싱, 포맷팅(예: 초/분/시간 변환, D-day 계산) 로직은 유틸리티 클래스 또는 Extension 메서드로 분리합니다.
  - 중복되는 상태 검증이나 필터링 로직은 계산 게터(`getter`)로 단일화합니다.

---

## 5. Flutter 위젯의 적절한 분리 (Widget Decomposition)

거대한 단일 위젯을 피하고 단일 책임 원칙(SRP)에 따라 적절한 크기로 분리합니다.

- **거대한 `build` 메서드 분해**:
  - `build` 메서드가 지나치게 길어지면 위젯 트리 구조를 한눈에 파악하기 어렵고 불필요한 전체 리빌드가 일어납니다.
  - 화면의 논리적 단위(예: 대시보드 히어로 카드, 과목 목록, 타이머 컨트롤러 등)별로 분리합니다.
- **헬퍼 메서드 vs 독립 위젯 클래스**:
  - 단순 UI 조각은 프라이빗 메서드(`Widget _buildExamCard()`)로 묶을 수 있지만,
  - 독립된 라이프사이클이나 자체 상태가 필요하거나, `const` 최적화가 필요한 경우 반드시 별도의 `StatelessWidget` / `StatefulWidget` 클래스로 추출합니다.
- **상태 범위(State Scope) 최소화**:
  - 잦은 갱신이 일어나는 UI(예: 1초 단위 타이머, 텍스트 필드 입력)는 해당 위젯 내부로 `StatefulWidget`을 국소화하여 화면 전체가 매초 리빌드되는 것을 방지합니다.

---

## 6. Null Safety 준수 (Robust Null Handling)

런타임 `NullPointerException`을 원천 차단하고 컴파일러의 정적 분석을 최대한 활용합니다.

- **강제 언래핑(`!`) 금지 원칙**:
  - `!` 연산자는 런타임 크래시를 유발할 수 있으므로 절대 남용하지 않습니다.
  - Null-aware 연산자(`?.`, `??`, `??=`)나 조기 반환(Early return guard) 패턴을 사용하여 안전하게 처리합니다:
    ```dart
    // Good
    final exam = exams.where((e) => e.id == id).firstOrNull;
    final title = exam?.subject ?? '과목 없음';

    // Bad
    final title = exams.firstWhere((e) => e.id == id)!.subject;
    ```
- **`late` 키워드 신중 사용**:
  - `late`는 `initState()`나 의존성 주입 등 초기화 시점이 확실히 보장되는 경우에만 사용합니다.
  - 가능하면 선언과 동시에 초기화하거나 Nullable(`?`)로 선언 후 방어 로직을 작성합니다.
- **0 나누기 및 빈 컬렉션 방어**:
  - 진행률 계산(`completed / total`) 시 `total == 0`인 경우 분모가 0이 되어 `NaN`이 발생하지 않도록 기본값(`0.0`) 처리합니다.

---

## 7. 정적 분석 및 검증 (`flutter analyze` Verification)

코드 작성 또는 수정 후에는 반드시 정적 분석을 통해 무결성을 입증합니다.

- **코드 수정 후 정적 분석 수행**:
  - Dart 코드를 생성하거나 변경한 뒤 터미널에서 반드시 아래 명령을 실행합니다:
    ```powershell
    flutter analyze
    ```
  - `analysis_options.yaml`에 정의된 모든 linter 규칙을 충족해야 합니다.
- **오류 및 경고 무관용**:
  - `error`뿐만 아니라 `warning`, `info` 레벨의 이슈(예: `deprecated_member_use`, 불필요한 중괄호, `if` 중괄호 누락 등)도 작업 범위에 맞게 점검하고 해결합니다.
- **단위/위젯 테스트 병행**:
  - 변경 사항이 기존 기능에 영향을 주지 않는지 `flutter test`를 실행하여 회귀 버그(Regression)를 방지합니다.

---

## 8. 스킬 발동 조건 (When to Activate)

이 스킬은 다음 상황에서 자동으로 활성화되어 가이드라인을 제공합니다:
1. **Dart/Flutter 신규 파일 생성 시**: 새로운 위젯, 모델, 서비스, 페이지 작성 시
2. **기존 Dart 코드 수정 및 리팩토링 시**: UI 개선, 버그 수정, 성능 최적화 진행 시
3. **Flutter 코드 리뷰 및 정적 분석 대응 시**: `flutter analyze` 결과 분석 및 린트 경고 수정 시
