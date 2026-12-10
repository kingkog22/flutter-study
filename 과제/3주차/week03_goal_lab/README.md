# 3주차 수업 과제 - StudyGoal

## 1. 실습 목적

Dart의 객체지향 프로그래밍과 Flutter의 상태 관리
개념을 활용하여 학습 목표 관리 기능을 구현한다.
FEATURE_CONTEXT.md를 작성하고 수용조건을 기반으로
AI를 활용하여 기능을 구현하고 검증한다.

## 2. 주요 기능

- 학습 목표 추가
- 공백 입력 방지 및 오류 메시지 표시
- 학습 목표 완료 및 미완료 상태 전환
- 상태 변경에 따른 화면 갱신

## 3. 학습 내용

- 클래스와 객체
- 생성자와 인스턴스 변수
- StatefulWidget
- setState()를 활용한 상태 변경
- TextEditingController를 활용한 입력 처리
- Given-When-Then 기반 수용조건 작성
- AI를 활용한 기능 구현 및 검증

## 4. AI 활용 및 구현 과정

FEATURE_CONTEXT.md에 사용자 목표, 사용자 스토리,
수용조건 AC1~AC3를 작성하였다.

기존 \_addGoal()의 동작을 확인하고,
\_toggleGoal()의 TODO 부분을 구현하였다.
StudyGoal 객체의 toggle() 메서드와 setState()를
활용하여 완료 상태가 화면에 반영되도록 하였다.

## 5. 실행 및 검증 결과

| 검증 항목       | 결과             |
| --------------- | ---------------- |
| Windows 앱 실행 | 정상 실행        |
| AC1 정상 입력   | PASS             |
| AC2 공백 입력   | PASS             |
| AC3 완료 전환   | PASS             |
| dart analyze    | No issues found! |
| flutter test    | 1개 테스트 통과  |

flutter analyze 실행 시 분석 서버 내부 오류가 발생하여
dart analyze를 통해 코드 분석을 수행하였다.

## 6. 실행 증거

### 초기 실행 화면

![Baseline](evidence/baseline.png)

### AC1 - 정상 입력

![AC1](evidence/ac1-valid.png)

### AC2 - 공백 입력

![AC2](evidence/ac2-empty.png)

### AC3 - 완료 전환

![AC3](evidence/ac3-complete.png)

### 코드 분석 및 테스트 결과

![Analysis](evidence/analysis_test.png)

## 7. 학습 소감

클래스와 객체를 활용하여 데이터를 관리하고,
setState()를 통해 객체의 상태 변경을 화면에
반영하는 방법을 이해하였다.

또한 코딩 전에 수용조건을 정의하면 AI에게
구체적인 구현 요청을 전달할 수 있으며,
구현 결과를 명확한 기준으로 검증할 수 있다는
점을 학습하였다.
