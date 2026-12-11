# StepUp 12주차 구현 기록

## 1. 교수님 피드백 및 반영 방향
- **교수님 피드백**: 발표 화면 옆에 화살표와 기능 설명을 추가하면 좋겠다는 의견을 받음.
- **반영 방향**: 발표자료 개선, 기존 [docs/PRD.md](docs/PRD.md) 유지.

## 2. 정책 및 스킬 적용 결과
| 구분 | 경로 | 적용 결과 |
| --- | --- | --- |
| 정책 | [GEMINI.md](GEMINI.md) | `StatefulWidget`·`setState` 및 메모리 상태 유지, 신규 패키지·추가 기능 제외, 기존 기능·디자인 유지 준수 |
| 스킬 | [.agents/skills/prd-check/SKILL.md](.agents/skills/prd-check/SKILL.md) | 구현 전후 `docs/PRD.md`·`docs/development-log.md`·`pubspec.yaml`·`lib/main.dart` 대조로 12주차 최소 범위 및 제약 준수 확인 |

## 3. 요구사항별 구현 상태 및 확인 근거
| 요구사항 ID | 내용 | 구현 상태 | 실제 확인 근거 |
| --- | --- | --- | --- |
| `M01` (`FR01`~`FR13`) | 과목 등록 및 선택 | 완료 (기존 유지) | `flutter test` `AC01`~`AC12`, `ST01`~`ST04` 통과 (`AC13` 수동 재실행은 이번 세션 미실행) |
| `M02`, `M03` | 시험·과제 일정 등록 및 조회 | 완료 (기존 유지) | `flutter test` `SC01`~`SC03` 통과 |
| `M04` | 공부 타이머 (시작·종료·경과 시간 표시) | 완료 (12주차 최소 범위) | `lib/main.dart` 구현, `flutter test` `TM01`(정상)·`TM02`(경계)·`TM03`(반복) 통과 |
| `M05`~`M09` | 공부 시간 기록·조회, 목표 달성률, 영구 저장, 일정 수정·삭제, D-day | 미구현 | 후속 주차 범위로 제외 |

## 4. 정적 분석 및 테스트 결과
| 검사 항목 | 결과 | 상세 내용 |
| --- | --- | --- |
| `flutter analyze` | 실패 | `FormatException` 및 분석 서버 종료 코드 255 발생 |
| `dart analyze` | 통과 | `No issues found!` |
| `flutter test` | 통과 | 총 22개 통과, 실패 0개 (기존 19개 + 신규 타이머 3개) |
| `flutter run -d windows` / `AC13` | 미실행 | 데스크톱 앱 직접 실행 및 재실행 초기화 수동 확인 미실행 |

## 5. 남은 일 및 다음 작업
- **남은 일**: 발표자료 개선(발표 화면 옆 화살표·기능 설명 추가), Windows 앱 직접 실행 및 `AC13` 확인, 미구현 필수 기능(`M05`~`M09`) 구현.
- **다음 작업**: 발표자료 수정 반영, `M05`(공부 시간 기록 및 조회) 구현 검토, Git 커밋 및 푸시.

https://github.com/kingkog22/flutter-study/commit/6593f333dfb30398bdda3e52b702194c3d94d431