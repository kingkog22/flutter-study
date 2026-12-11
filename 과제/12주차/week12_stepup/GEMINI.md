# StepUp 프로젝트 정책

## 범위 및 PRD 준수
- 기준 문서: [docs/PRD.md](docs/PRD.md), [docs/development-log.md](docs/development-log.md)
- 기존 구현 기능(과목 등록·선택, 시험·과제 일정 등록·조회)과 기존 디자인(Material 3, 민트/화이트 테마, 공통 카드/레이아웃)을 훼손하지 않는다.
- 12주차 최소 범위(공부 타이머 시작·종료 및 경과 시간 표시)만 구현하며, 요청되지 않은 추가 기능·디자인 변경·불필요한 문서를 만들지 않는다.

## 기술 제약
- `StatefulWidget`과 `setState`만 사용한다.
- 메모리 기반 상태만 유지하며 영구 저장(`SharedPreferences`, DB), 외부 서버/API, 신규 패키지를 추가하지 않는다.
- `dart:async`의 `Timer` 등 Flutter/Dart 기본 라이브러리만 사용한다.

## 검증 및 기록 원칙
- 변경 후 `flutter analyze`, `dart analyze`, `flutter test`를 실행하여 정상·경계·반복 동작을 확인한다.
- 실패하거나 미실행한 검사는 숨기지 않고 실제 결과 그대로 기록한다.
