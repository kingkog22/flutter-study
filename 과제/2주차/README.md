# 2주차 수업 과제 - 첫 Flutter 실행 증거 묶음

## 1. 개발환경 체크리스트

- [x] git --version 실행 확인
- [x] flutter --version 실행 확인
- [x] flutter doctor -v 개발환경 진단
- [x] flutter devices 실행 대상 확인
- [x] Windows 환경에서 Flutter 앱 실행
- [ ] Android 환경에서 Flutter 앱 실행

| 항목        | 확인 결과       |
| ----------- | --------------- |
| Git         | 2.55.0          |
| Flutter     | 3.47.4          |
| Dart        | 3.13.3          |
| 운영체제    | Windows 11      |
| 실행 대상   | Windows Desktop |
| Android SDK | 미설정          |
| 네트워크    | 재진단 후 정상  |

Android SDK가 설정되어 있지 않아 Android 실행은
수행하지 못하였다. 현재 사용 중인 Windows 개발환경에서
앱을 실행하고 정상 동작 여부를 확인하였다.

## 2. 첫 Flutter 앱 실행

- 프로젝트명: week2_first_app
- 실행 명령: flutter run -d windows
- Device ID: windows
- 실행 날짜: 2026년 12월 10일
- 실행 시각: 16:26
- 실행 결과: 정상 실행

Text 위젯의 문구, 글자 크기, 색상 및 배경색을 변경하였다.
변경한 문구가 Windows 앱 화면에 정상적으로 표시되는
것을 확인하였다.

## 3. GitHub 저장소 및 커밋

- 저장소: https://github.com/kingkog22/flutter-study
- 커밋 메시지: 2주차 수업 과제
- Commit ID: [커밋 후 확인]

## 4. 학습기록

### 목표

Flutter 개발환경을 점검하고 Windows 환경에서
직접 문구를 수정한 첫 Flutter 앱을 실행한다.

### 관찰

flutter doctor -v 실행 결과 Android SDK 미설정과
네트워크 연결 오류가 발견되었다.

### 원인

Android SDK를 Flutter에서 찾지 못했으며,
최초 진단 시 외부 서버의 주소 조회에 실패하였다.

### 행동

nslookup 명령으로 GitHub와 pub.dev의 DNS 조회를
확인하고 flutter doctor -v를 다시 실행하였다.
이후 Flutter 프로젝트를 생성하고 main.dart를 수정하였다.

### 결과

재진단 결과 네트워크 오류가 해소되었으며,
Windows 환경에서 수정한 Flutter 앱이 정상 실행되었다.
Android SDK 미설정 문제는 남아 있다.

### 다음

Flutter의 기본 위젯 구조와 상태 관리 방법을
학습하고 이후 실습에 적용한다.

## 5. 실행 증거

screenshots 폴더에 개발환경 진단, 네트워크 재진단
및 Flutter 앱 실행 화면을 첨부하였다.

## 6. 코드 분석 결과

flutter analyze 실행 중 분석 서버 내부 오류가 발생하였다.
flutter clean 및 flutter pub get을 실행한 후
dart analyze를 통해 코드 분석을 진행하였다.

최종 결과: No issues found!
