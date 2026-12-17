# 스케줄관리 (schedule_hj)

Flutter로 만든 Android용 스케줄 관리 앱입니다. 일정·사진은 모두 휴대폰 안에만 저장됩니다.

| 항목 | 값 |
|---|---|
| 앱 표시 이름 | 스케줄관리 |
| 패키지(applicationId) | `com.ym.schedule_hj` |
| Flutter | stable 3.50.3 (Dart 3.12+) |
| 최소 Android | 7.0 (API 24) |
| 상태 관리 | `ChangeNotifier` + `provider` |

## 기능
- **캘린더**: 월/2주/주 보기, 날짜별 분류 색 점 표시, 선택한 날의 일정과 완료 개수
- **목록**: 앞으로 1주·30일·90일·1년 일정, 제목·메모 검색, 분류 필터, 완료 숨기기
- **일정**: 제목, 분류 6종(업무·개인·공부·약속·건강·기타), 종일/시간, 종료 시각, 반복(매일·매주·매월), 메모
- **사진**: 카메라 촬영 / 갤러리 선택, 여러 장 첨부, 전체 화면 확대 보기
- **알림**: 정각·5분·10분·30분·1시간·3시간·하루 전 (종일 일정은 당일/전날 오전 9시), 반복 일정은 매회 알림, 재부팅 후 자동 복원, 알림을 누르면 해당 일정 열림
- **완료 체크**: 반복 일정은 회차(날짜)별로 따로 저장
- **설정**: 테마(시스템/밝게/어둡게), 기본 알림, 알림·정확한 알람 권한 상태 확인, 테스트 알림

## 폴더 구조
```
lib/
  main.dart                  앱 시작, Provider 연결, 알림 탭 처리
  theme.dart                 색상·테마 (보라→핑크 그라데이션)
  models/schedule.dart       일정 모델, 분류·반복·알림 옵션
  services/                  저장(SharedPreferences), 사진(image_picker), 알림
  state/                     ScheduleStore, SettingsStore (ChangeNotifier)
  screens/                   홈, 캘린더, 목록, 설정, 편집, 상세, 사진 보기
  widgets/schedule_tile.dart 일정 카드
android/app/
  build.gradle.kts           디슈가링, R8 축소, 서명 설정
  proguard-rules.pro         R8 규칙 (알림/Gson/WorkManager 포함)
  src/main/AndroidManifest.xml
  src/main/res/              앱 아이콘(S), 알림 아이콘, keep.xml
.github/workflows/build-apk.yml
tools/make_icons.py          아이콘 다시 만들 때 사용 (python3 + cairocffi)
```

`android/` 폴더에는 직접 수정한 파일만 들어 있습니다. 나머지(gradle wrapper, `settings.gradle.kts`, `styles.xml` 등)는
GitHub Actions에서 `flutter create`가 **없는 파일만** 생성하며, 위 파일들은 덮어쓰지 않습니다.

## GitHub에서 빌드하기
1. GitHub에 새 저장소를 만들고 이 폴더 내용을 그대로 올립니다 (`.github` 폴더 포함).
2. `main` 브랜치에 push하면 **Actions → Build Android APK**가 자동 실행됩니다. (수동 실행: Run workflow)
3. 완료 후 실행 화면 아래 **Artifacts → schedule_hj-apk**를 내려받아 압축을 풀면 APK가 있습니다.

### 서명 (선택)
저장소 **Settings → Secrets and variables → Actions**에 아래 4개를 등록하면 릴리스 키로 서명합니다.
없으면 debug 키로 서명되어 설치는 되지만, 나중에 키를 바꾸면 기존 앱을 지우고 다시 설치해야 합니다.

| Secret | 내용 |
|---|---|
| `KEYSTORE_BASE64` | `base64 -w 0 upload-keystore.jks` 결과 |
| `KEYSTORE_PASSWORD` | 키스토어 비밀번호 |
| `KEY_ALIAS` | 키 별칭 |
| `KEY_PASSWORD` | 키 비밀번호 |

## 권한과 기능 대응
| 권한 | 쓰는 기능 |
|---|---|
| `POST_NOTIFICATIONS` | 일정 알림 표시 (Android 13+, 첫 실행 때 요청) |
| `VIBRATE` | 알림 진동 |
| `RECEIVE_BOOT_COMPLETED` | 재부팅 후 예약 알림 복원 |
| `SCHEDULE_EXACT_ALARM` (API 32 이하) / `USE_EXACT_ALARM` (API 33+) | 정해진 시각에 정확히 알림 |
| (권한 없음) 카메라 | `image_picker`가 기본 카메라 앱을 호출하므로 `CAMERA` 권한이 필요 없고, 선언하면 오히려 촬영이 실패합니다. `<queries>`에 `IMAGE_CAPTURE`만 등록 |
| (권한 없음) 갤러리 | Android Photo Picker 사용 |

**Info.plist**: 대상이 Android뿐이라 iOS 폴더와 Info.plist는 만들지 않았습니다. 나중에 iOS를 추가하면
`NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription` 두 키를 넣어야 합니다.

**ProGuard**: 지금은 WorkManager를 쓰는 패키지(home_widget, workmanager 등)가 없지만, R8 축소를 켜 두었기 때문에
`proguard-rules.pro`를 포함했고 WorkManager 규칙도 미리 넣어 두었습니다.

## 버전 올리기
`pubspec.yaml`의 `version: 1.0.0+1`에서 `+` 뒤 숫자(빌드 번호)를 올려야 기존 앱 위에 업데이트 설치가 됩니다.
