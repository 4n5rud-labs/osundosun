# 오손도손 앱 (Flutter)

디자인 캔버스의 화면을 Flutter로 옮긴 앱입니다. 서버 주소(`API_BASE_URL`)를 넣어 빌드하면 실제 서버에 붙고, 넣지 않으면 모든 데이터가 메모리 안의 가짜 리포지토리(Fake)에서 나옵니다. 가짜 모드는 앱을 껐다 켜면 처음 상태로 돌아갑니다.

## 실행

```bash
cd app
flutter pub get
flutter run                                   # 가짜 모드, 시작 화면부터
flutter run --dart-define=INITIAL_ROUTE=/home # 가짜 모드, 홈부터 바로
flutter run --dart-define-from-file=config/dart_defines.json            # 실제 서버
flutter build apk --release --dart-define-from-file=config/dart_defines.json  # 가족에게 줄 APK
```

Flutter 3.47 이상, Dart 3.13 이상에서 확인했습니다. Android만 대상이라 `ios/` 폴더는 만들지 않았습니다.

## 확인 방법

```bash
flutter analyze   # 경고 0개
flutter test      # 모든 화면을 기본 글씨, 아주 큰 글씨로 한 번씩 열어 예외와 넘침을 잡는다
flutter test test/shots --update-goldens --run-skipped   # 화면 PNG를 test/shots/out에 뜬다 (git 제외)
```

새 화면을 만들면 `test/screens_smoke_test.dart`의 경로 목록에도 넣어 주세요.

## 폴더 구조

```
lib/
  main.dart, app.dart        앱 시작, 테마, 한국어, 글씨 크기
  core/
    theme/                   색(AppColors), 글자(AppText), 크기(AppSizes), 테마
    widgets/                 공통 위젯 (버튼, 칩, 입력, 행, 시트, 토스트, 실패 화면, 캐릭터)
    router/                  경로 상수(routes.dart)와 경로표(app_router.dart)
    data/                    AppFailure, 가짜 지연, AsyncValue 합치기
    model/                   먼지 캐릭터 색(MascotColor)
    preferences/             글씨 크기
    util/                    날짜 문구, 조사(은/는, 이/가), 숫자 쉼표
  features/<기능>/
    data/<기능>_models.dart          화면이 쓰는 모델
    data/<기능>_repository.dart      인터페이스
    data/fake_<기능>_repository.dart 가짜 구현
    <기능>_providers.dart            리포지토리 바인딩과 조회 provider
    ui/                              화면
```

기능 폴더: onboarding(처음 들어올 때), home, status(지금 우리 가족), daily_pick(오늘의 한 명), notifications, calendar, anniversary(기념일과 위시리스트), album, bucket, more(전체 탭), steps(함께 걷기), memo, poll, settings, family(가족과 구성원 공통).

## Spring에 빗대면

| Flutter 쪽 | Spring 쪽 |
| --- | --- |
| `XxxRepository` 인터페이스 | Repository 인터페이스 |
| `FakeXxxRepository` | 테스트용 인메모리 구현 |
| `xxxRepositoryProvider` | `@Bean` 등록. 여기서 돌려주는 구현만 바꾸면 화면 코드는 그대로 |
| `FutureProvider` (예: `memosProvider`) | 서비스의 조회 메서드 + 캐시. 화면은 `ref.watch`로 구독 |
| `ref.invalidate(...)` | 캐시 비우기(`@CacheEvict`). 저장 뒤 목록을 다시 불러온다 |
| `app_router.dart` | `@RequestMapping`을 한 파일에 모은 것 |
| `AppFailure` | 공통 예외 계층. 서버 ProblemDetail의 code를 여기로 바꿔 끼운다 |

기능마다 `ApiXxxRepository`(서버)와 `FakeXxxRepository`(가짜)가 같은 인터페이스를 구현하고, `xxxRepositoryProvider`가 `useApi`(서버 주소가 있는지)로 하나를 고릅니다. 화면은 어느 쪽인지 모릅니다.
openapi-generator 대신 손으로 JSON을 옮긴 이유: 서버 DTO가 record라 모양이 단순하고, 생성 코드를 한 번 더 감싸는 것보다 짧고 읽기 쉬워서입니다. 서버 DTO가 바뀌면 `test/api/`의 JSON도 같이 바꿉니다.

## 목 데이터 규칙

- 가족: 엄마 박순자(코랄, 만든 사람), 아빠 김철수(하늘), 나 김민준(민트), 동생 김민지(노랑).
- 초대 링크 붙여넣기에서 토큰이 `expired`로 시작하면 만료된 초대 화면, `invalid`로 시작하면 쓸 수 없는 링크 화면이 나옵니다. 다른 22자 토큰은 모두 들어갈 수 있습니다.
- 키와 주소(서버 주소, 카카오 앱 키, 구글 웹 클라이언트 ID, 오류 알리기 메일)는 `config/dart_defines.json`에 넣고 `--dart-define-from-file=config/dart_defines.json`으로 빌드합니다. 이 파일은 git에 올리지 않고, 모양은 `config/dart_defines.example.json`에 있습니다. 메일 주소가 비어 있으면 오류 알리기는 안내 토스트만 띄웁니다.
- 릴리스 APK 서명: `C:\keys\osondoson-key.properties`를 `android/key.properties`로 복사한 뒤 `flutter build apk --release`. 이 파일이 없으면 디버그 키로 서명되니 가족에게 줄 APK는 꼭 파일이 있는 상태로 만듭니다.
- 캘린더, 앨범, 기념일은 오늘 날짜를 기준으로 만들어집니다. 오늘의 한 명은 2026년 10월 26일로 고정입니다.
- 없는 id로 들어가면 지워진 내용 화면이 나옵니다 (예: `/memo/없는id`).

## 디자인과 다르게 한 곳

- 시작 화면: 디자인은 카카오와 Apple이지만, 인증 계획에 맞춰 카카오와 Google로 넣었습니다.
- 잠긴 메모: `local_auth`로 지문이나 화면 잠금을 확인한 뒤 엽니다. 화면 잠금이 없는 폰은 확인할 방법이 없어 바로 열고 잠금을 켜 두라고 알립니다.
- 함께 걷기와 알림 허용: 가짜 모드에서는 묻는 시늉만 하고, 서버 모드에서는 FCM 알림과 Health Connect 걸음 수 권한을 차례로 묻습니다.

## 지키는 규칙

- 화면 문구에 가운뎃점, 엠대시, 꺾쇠를 쓰지 않고 문장을 끝맺습니다.
- 목록 행 아이콘 상자, 상태 색 알약, 아바타 위 배지, 점선 업로드 칸, 화면마다 붙는 회색 안내문을 쓰지 않습니다. 알약은 "아직 안 했어요"처럼 내가 해야 할 일에만 씁니다.
- 키, 시크릿, 서명 키(`*.jks`, `key.properties`, `google-services.json`, `.env`)는 git에 넣지 않습니다.

## 서버에 붙는 구조

| 파일 | 하는 일 |
|---|---|
| `core/api/api_client.dart` | dio 하나. 모든 요청이 지나가고, 실패는 `failureFrom`으로 `AppFailure`가 된다 |
| `core/api/auth_interceptor.dart` | 토큰 붙이기. 401 `TOKEN_EXPIRED`면 한 번만 갱신하고 다시 보낸다(동시 요청은 줄 세워 갱신 한 번) |
| `core/api/token_store.dart` | 토큰과 기기 ID를 Android Keystore에 저장 |
| `core/api/session.dart` | 로그인, 로그아웃, 탈퇴, 지금 보는 가족. 가족을 바꾸면 가족 단위 리포지토리가 새로 만들어져 모든 화면이 다시 불러온다 |
| `core/api/media_uploader.dart` | 사진을 서버가 서명한 R2 주소로 바로 올리고 mediaId를 받는다 |
| `core/device/push_service.dart` | FCM 토큰 등록과 해제, 앱이 켜져 있을 때 온 알림 띄우기, 알림을 누르면 화면 열기 |
| `core/device/steps_sync.dart` | Health Connect에서 최근 7일 걸음을 읽어 올리기 |
| `core/device/device_sync.dart` | 앱을 열고 돌아올 때(15분 간격) 토큰, 걸음, 기기 상태를 한 번에 보내기 |
| `core/device/app_update.dart` | 앱을 열고 돌아올 때(30분 간격) 새 버전을 묻고, 꼭 필요하면 라우터가 업데이트 화면으로 막는다. 버튼을 누르면 APK를 받아 설치 창을 연다 |
| `core/device/device_lock.dart` | 잠긴 메모를 열기 전 지문이나 화면 잠금 확인 |
| `core/widgets/saving_guard.dart` | 저장 버튼 공통 처리. 실패하면 로딩을 풀고 서버 문장을 토스트로 띄운다 |
| `features/auth/data/social_login.dart` | 카카오, 구글 SDK로 ID 토큰 받기 |

로그인 흐름: 소셜 SDK로 ID 토큰을 받아 `POST /auth/login/{kakao|google}`로 우리 토큰을 받습니다. 라우터 `sessionRedirect`가 로그인 전이면 시작 화면으로, 가족이 없으면 가족 만들기로 보냅니다. 초대 링크로 열렸으면 시작 화면이 링크를 기억했다가 로그인 뒤 그 링크로 돌아갑니다.

빌드 전에 PC에 있어야 하는 파일(모두 git에 올리지 않습니다):

- `config/dart_defines.json`: 레포 루트 `secrets/app/dart_defines.json`을 복사합니다.
- `android/app/google-services.json`: `secrets/firebase/google-services.json`을 복사합니다. 없으면 푸시 없이 빌드됩니다.
- `android/key.properties`: 릴리스 서명. 위 목 데이터 규칙을 봅니다.

아직 붙이지 않은 것:

- 폰 캘린더의 개인 일정 올리기(`PUT /me/calendar-share/events`): 폰 캘린더를 읽는 플러그인이 필요합니다. 공유 설정 저장까지만 됩니다.
- 작은 사진(썸네일) 올리기: 지금은 원본만 올리고 서버가 목록에도 원본 주소를 줍니다. 고를 때 화질 85로 줄입니다.
- 사진 찍은 때: EXIF를 읽지 않아 올린 때로 저장됩니다.
- 걸음 수는 앱을 열 때만 올립니다. 앱을 며칠 열지 않으면 그동안 가족 걸음에 빠집니다(백그라운드 올리기 없음).
- 알림함은 최근 50개, 앨범 날짜별 보기는 1,000장까지만 불러옵니다.
