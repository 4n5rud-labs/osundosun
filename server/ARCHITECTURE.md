# 오손도손 서버 구조

가족끼리 일정, 사진, 메모, 상태를 나누는 앱의 API 서버다. Spring Boot 4.1, Java 25, PostgreSQL 18, Flyway로 만든다. 이 문서는 코드를 처음 읽는 사람이 어디서부터 보면 되는지와, 코드 전체에 걸친 규칙이 왜 그런지를 적는다. 클래스와 메서드 하나하나의 설명은 각 파일의 Javadoc에 있다.

## 1. 패키지 구조

기능(도메인)별로 먼저 나누고, 그 안에서 계층으로 나눈다(feature-first). 기능 하나를 고칠 때 한 폴더 안에서 끝나게 하려는 것이다. 계층별로 먼저 나누면(controller/, service/ 아래에 모든 기능) 기능 하나 고칠 때 폴더 다섯 개를 오가게 된다.

```
com.osondoson.server
├── ServerApplication          진입점
├── global                     모든 기능이 같이 쓰는 것
│   ├── config                 Clock
│   ├── entity                 UuidEntity(모든 엔티티의 부모)
│   ├── error                  ErrorCode, CustomException, GlobalExceptionHandler
│   ├── scheduling             ScheduledJobs(저절로 도는 일의 시간표 한 장), 스케줄링 켜고 끄기
│   └── security               JWT 검증, @CurrentUserId, 비활성 계정 막기
└── domain
    ├── auth                   소셜 로그인, 우리 토큰 발급, 리프레시 회전
    ├── user                   내 프로필, 탈퇴
    ├── family                 가족, 구성원, 호칭, 초대 링크(안내 페이지 포함), 빈 가족 정리, FamilyAccess
    ├── status                 내 상태와 하트, 한마디
    ├── steps                  함께 걷기
    ├── memo                   가족 메모(본문 암호화)
    ├── calendar               가족 일정, 반복, 개인 일정 공유, 미리 알림
    ├── anniversary            기념일(음력 포함)
    ├── wish                   위시리스트
    ├── bucket                 버킷리스트
    ├── poll                   가족 투표
    ├── dailypick              오늘의 한 명
    ├── media                  사진 파일(presigned 업로드)
    ├── album                  앨범, 폴더, 하트, 댓글, 오늘의 한 장
    ├── notification           알림함, 푸시 보내기, 알림 설정
    ├── legal                  약관과 동의
    ├── app                    앱 버전 안내, 기기 상태
    └── export                 사진과 메모 내려받기
```

도메인 하나는 보통 이렇게 생겼다.

| 위치 | 하는 일 | Spring으로 치면 |
| --- | --- | --- |
| `XxxController` | 경로, 요청 검증(@Valid), 상태 코드만 정한다. 로직은 없다. | `@RestController` |
| `XxxService` | 권한 확인, 규칙, 트랜잭션 경계. 다른 도메인은 이 클래스의 public 메서드만 부른다. | `@Service` + `@Transactional` |
| `repository/` | DB 읽기와 쓰기. 메서드 이름 쿼리, JPQL, 필요하면 네이티브 SQL. | Spring Data JPA |
| `entity/` | 테이블 한 줄. 상태를 바꾸는 메서드(예: `rename`)를 엔티티에 둔다. | `@Entity` |
| `dto/` | 요청과 응답 record. 엔티티를 응답으로 바로 내보내지 않는다. | |
| `XxxErrorCode` | 그 도메인의 에러 코드 enum. | |

## 2. 요청 하나가 지나가는 길

```
앱 ─HTTPS─▶ Caddy ─▶ Spring Security(JWT 검증) ─▶ UserStatusInterceptor(비활성 계정 막기)
   ─▶ Controller(@CurrentUserId로 내 id) ─▶ Service(FamilyAccess로 구성원 확인 ─▶ 규칙 ─▶ Repository)
   ─▶ 응답 record, 또는 CustomException ─▶ GlobalExceptionHandler ─▶ ProblemDetail
```

1. 액세스 토큰(HS256, 15분)에는 사용자 id만 있다. 가족 id를 넣지 않은 이유는 가족을 나가거나 들어와도 토큰을 다시 받지 않게 하려는 것이다. 구성원인지는 요청마다 DB로 확인한다.
2. 컨트롤러는 `@CurrentUserId UUID userId`로 내 id를 받는다. `CurrentUserIdArgumentResolver`가 SecurityContext에서 꺼내 준다(`@AuthenticationPrincipal`과 같은 역할을 우리 타입으로).
3. 가족 콘텐츠의 경로는 모두 `/api/v1/families/{familyId}/...`이고, 서비스의 첫 줄은 `familyAccess.requireActiveMember(familyId, userId)`다. 구성원이 아니면 403이 아니라 404 FAMILY_NOT_FOUND를 돌려준다. 403이면 그 id의 가족이 있다는 사실을 알려 주게 된다.
4. 내 것만 다루는 경로(내 상태, 알림 설정, 기기)는 `/api/v1/me/...`다.

## 3. 에러 응답

봉투(`{success, data, error}`)로 감싸지 않는다. 성공은 응답 record 그대로, 실패는 RFC 9457 ProblemDetail에 `code`를 붙인다.

```json
{ "type": "about:blank", "title": "Not Found", "status": 404,
  "detail": "가족을 찾을 수 없습니다.", "code": "FAMILY_NOT_FOUND" }
```

- 앱은 `code`로 분기하고 `detail`은 그대로 보여 줄 수 있는 한국어 문장이다.
- 도메인마다 `ErrorCode`를 구현한 enum을 둔다. enum 이름이 곧 code다.
- 서비스는 `throw new CustomException(XxxErrorCode.YYY)`만 하고, 응답 모양은 `GlobalExceptionHandler` 한곳에서 정한다. 검증 오류(400), 인증 오류(401, `ProblemDetailAuthenticationEntryPoint`), 권한 오류(403)도 같은 모양이다.

## 4. 엔티티 규칙

- **id는 앱에서 만든다.** `UuidEntity`가 UUID를 미리 만들고 `Persistable`로 새 줄임을 알려서 `save()`가 merge용 SELECT 없이 바로 INSERT 한다.
- **연관 매핑(@ManyToOne 등)을 쓰지 않고 id만 든다.** 지연 로딩과 N+1이 어디서 터질지 코드만 봐서는 알기 어렵기 때문이다. 대신 목록을 만들 때는 필요한 것을 id 목록으로 한 번에 읽어 Map으로 붙인다(예: `AlbumService.toResponses`는 사진 60장에 쿼리 4번). 새 목록 API를 만들 때도 반복문 안에서 리포지토리를 부르지 않는다.
- **시간은 `Clock`을 주입받아 `Instant.now(clock)`으로 읽는다.** 테스트가 시계를 돌려 "다음 날", "10분 뒤"를 재현하려는 것이다(`MutableClock`).
- **날짜는 가족 시간대로 계산한다.** DB에는 `timestamptz`(Instant)로 저장하고, "오늘", "이번 달", "아침 9시"는 `family.timezone`(기본 Asia/Seoul)으로 바꿔 계산한다. 서버 VM은 미국 리전이라 서버 시간대를 쓰면 날짜가 하루 어긋난다.
- **쓰기만 하는 줄은 upsert 쿼리로 쓰고 엔티티는 읽기용으로 둔다.** 하트, 오늘의 한 장, 기기 토큰처럼 "있으면 바꾸고 없으면 넣기"인 것들이다.

## 5. 동시에 들어오는 요청

가족 앱이라도 같은 버튼을 두 번 누르거나 두 사람이 동시에 누르는 일은 생긴다. 세 가지 방법을 상황에 맞게 쓴다.

| 방법 | 언제 | 예 |
| --- | --- | --- |
| `INSERT ... ON CONFLICT` | "한 번만 있어야 하는 줄"을 만들 때. 유니크 인덱스가 판정한다. | 하트, 나도, 오늘의 한 장, 버킷 폴더, 기기 토큰, 하루 한 번 알림 자리(`Notifier.claimDaily`) |
| 비관적 락(`SELECT ... FOR UPDATE`) | 읽고 판단한 뒤 쓰는 일이 겹치면 안 될 때. | 투표 줄(표, 선택지 더하기, 끝내기), 리프레시 토큰 회전 |
| `FOR UPDATE SKIP LOCKED` | 여러 일꾼이 큐에서 일감을 나눠 가질 때. | 푸시 보낼 알림 집기(`NotificationRepository.claimForPush`) |

낙관적 락(@Version)은 쓰지 않았다. 실패하면 앱이 다시 보내야 하는데, 가족 앱에서 "다른 사람이 먼저 바꿨어요, 다시 해 주세요"는 겪게 하고 싶지 않은 화면이다.

## 6. 사진 올리기(presigned URL)

사진 파일은 서버를 거치지 않고 앱이 저장소(GCS, S3 호환)로 바로 올린다. e2-micro 서버로 20MB 사진을 받으면 메모리와 네트워크가 바로 막힌다.

```
1. 앱 ─POST /families/{id}/media/uploads─▶ 서버: media_object 줄(PENDING)과 서명된 PUT 주소 2개(원본, 작은 사진)
2. 앱 ─PUT─▶ 저장소: 파일을 바로 올린다
3. 앱 ─POST /photos (mediaId)─▶ 서버: MediaService.attach로 ATTACHED, 앨범 사진 줄 생성
4. 보여 줄 때: MediaService.urlsOf로 1시간짜리 서명된 GET 주소를 한 번에 만든다
5. PendingMediaCleanupJob: 하루 지나도 PENDING인 파일(올리다 만 것)을 지운다
```

다른 도메인(앨범, 위시, 버킷)은 파일을 직접 다루지 않고 `mediaId`만 든다.

## 7. 알림(트랜잭셔널 아웃박스)

알림을 남기는 쪽은 `Notifier.toOthers/toAll/toMembers`만 부른다.

1. `Notifier`는 부르는 쪽 트랜잭션 안에서 받는 사람마다 `notification` 줄을 쓴다. 이 줄이 알림함의 한 줄이면서 푸시 보낼 일감이다(`push_status`).
2. 설정이 꺼졌거나 조용한 시간이면 처음부터 SKIPPED로 써서 알림함에만 남긴다.
3. `PushDispatcher`가 5초마다 PENDING 줄을 집어 FCM으로 보낸다. 집기, 보내기, 결과 적기를 나눠서 FCM을 기다리는 동안 DB 커넥션을 잡지 않는다.

서비스에서 FCM을 바로 부르지 않는 이유: 트랜잭션이 롤백돼도 푸시는 이미 나가 버리고, FCM이 느리면 API 응답도 같이 느려진다. 아웃박스면 커밋된 알림만 나가고, 서버가 보내다 꺼져도 5분 뒤 다시 집힌다.

글은 받는 사람마다 만든다. 제목의 `{actor}`가 받는 사람이 정한 호칭(없으면 본명)과 조사로 바뀐다("엄마가 상태를 바꿨어요"). 같은 사람이 10분 안에 상태를 또 바꾸면 한 줄로 합친다.

## 7-1. 초대 링크

초대는 링크 하나다(`https://osondoson.togetherbros.uk/i/{token}`). 토큰은 16바이트 난수(base64url 22자)이고 24시간 동안 여러 명이 쓸 수 있다. 새 링크를 받으면 이전 링크는 무효다.

```
1. 앱 ─POST /families/{id}/invites─▶ 서버: token, url, expiresAt. 앱은 url을 공유 시트로 보낸다
2. 받은 사람이 링크를 누른다
   - 앱이 있고 App Links 확인이 끝났으면 앱이 바로 열린다(/.well-known/assetlinks.json)
   - 아니면 InviteLinkController의 안내 페이지(/i/{token}). "앱에서 열기"는 intent:// 주소, 없으면 APK 내려받기
3. 앱 ─GET /invites/{token}─▶ 가족 이름과 인원 확인 ─POST /invites/{token}/accept─▶ 가족 홈
```

토큰을 추측할 수 없어 숫자 때 있던 시도 횟수 제한은 없다. 안내 페이지는 로그인 없이 열리므로 가족 이름을 넣지 않는다.

## 7-2. 빈 가족 정리

마지막 사람이 나가면 `family.deleted_at`만 찍힌다. 30일 뒤 `FamilyPurgeJob`가 저장소의 원본과 썸네일을 먼저 지우고, `DELETE FROM family` 한 줄로 DB를 지운다. 딸린 줄은 V11에서 CASCADE로 바꾼 외래 키를 따라 같이 지워진다.
`photo.media_id`와 `family_member.invite_id`는 일부러 CASCADE로 두지 않았다. 파일 줄이나 초대 줄 하나를 지울 때 사진이나 구성원이 몰래 같이 지워지면 안 되기 때문이다.
새 표를 만들 때 `family_id`나 구성원을 가리키는 외래 키는 `ON DELETE CASCADE`로 만든다. 그렇지 않으면 정리 작업이 그 가족에서 외래 키 오류로 멈춘다(로그에 남고 다음 날 다시 시도한다).

## 8. 스케줄러

`@Scheduled`는 `global/scheduling/ScheduledJobs` 한 파일에만 있다. 이 파일은 "언제"만 정하고 각 도메인의 `*Job.runAt(now)`를 부른다. 컨트롤러가 서비스를 부르는 것과 같은 관계다.
로직을 도메인에 남긴 이유: 가족이나 사진 코드를 고칠 때 그 정리 로직도 같은 폴더에 있어야 같이 고치기 쉽다.

| 언제 | `ScheduledJobs` 메서드 | 부르는 도메인 클래스 | 하는 일 |
| --- | --- | --- | --- |
| 5초마다 | `dispatchPush` | `PushDispatcher` | 푸시 보내기 |
| 1분마다 | `remindEvents` | `EventReminderJob` | 일정 미리 알림 |
| 매시 정각 | `openDailyPick` | `PickOpenJob` | 가족 시간대 9시가 지난 가족에게 오늘의 질문 알림 |
| 매시 정각 | `remindAnniversaries` | `AnniversaryReminderJob` | 기념일 당일과 일주일 전 알림 |
| 매시 30분 | `cleanPendingMedia` | `PendingMediaCleanupJob` | 하루 지나도 붙지 않은 파일 지우기 |
| 새벽 4시 | `cleanRefreshTokens` | `RefreshTokenCleanupJob` | 만료된 리프레시 토큰 지우기 |
| 새벽 4시 10분 | `cleanNotifications` | `NotificationCleanupJob` | 90일 지난 알림 지우기 |
| 새벽 4시 20분 | `purgeEmptyFamilies` | `FamilyPurgeJob` | 빈 가족을 30일 뒤 사진 파일까지 완전히 지우기 |

- 하루 한 번 보내는 알림은 `Notifier.claimDaily`로 자리를 먼저 잡는다. 서버를 다시 켜거나 두 대가 돌아도 같은 날 두 번 가지 않는다.
- 테스트는 `scheduling.enabled=false`로 자동 실행을 끄고(`SchedulingConfig`) `*Job.runAt`에 원하는 시각을 넣어 직접 부른다.
- 새 작업을 더할 때는 도메인에 `*Job`을 만들고 `ScheduledJobs`에 한 줄을 더한다. 새벽 정리는 4시 30분 백업 뒤 빈 칸에 둔다.

## 9. 보안과 키

- 키와 시크릿은 모두 환경변수로만 읽고 git에 넣지 않는다. 목록은 `deploy/env.example`, 만드는 법은 키 설정 문서에 있다.
- 필수 키가 비어 있으면 서버가 켜지면서 어떤 환경변수가 없는지 말하고 멈춘다(`JwtProperties`, `MemoProperties`, `S3ObjectStorage`, `FcmPushSender`). 틀린 설정으로 조용히 뜨는 것보다 낫다.
- 소셜 로그인은 앱 SDK가 받은 ID 토큰을 서버가 구글과 카카오의 JWKS로 검증한다. 리다이렉트 방식(OAuth2 Client)은 쓰지 않는다.
- 리프레시 토큰은 불투명 난수이고 DB에는 SHA-256 해시만 둔다. 쓸 때마다 새것으로 바꾸고, 이미 바꾼 토큰이 다시 오면 훔친 것으로 보고 그 기기 세션을 끊는다.
- 메모 본문은 AES-256-GCM으로 암호화해 저장한다(`MEMO_ENCRYPTION_KEY`). 이 키를 잃으면 메모를 다시 읽을 수 없다.

## 10. 프로필

| 프로필 | 쓰는 곳 | 다른 점 |
| --- | --- | --- |
| (기본) | 모든 곳의 바탕 | 키는 환경변수에서 읽는다. |
| `local` | PC 개발 | 키 없이 뜬다. 로그인은 idToken에 `dev:아무거나`, 사진은 가짜 저장소, 푸시는 로그만. |
| `prod` | GCP VM | 요청 스레드 20, DB 커넥션 5 등 1GB 메모리에 맞춘 값. JVM 옵션과 설치는 `deploy/README.md`. |

## 11. 테스트

- `./gradlew test`. 통합 테스트는 Testcontainers로 진짜 PostgreSQL을 띄우므로 Docker가 켜져 있어야 한다.
- 가족 기능 테스트는 `support/FamilyIntegrationTestSupport`를 상속해 가입, 가족 만들기, 초대를 한 줄로 준비한다.
- 마이그레이션은 `src/main/resources/db/migration/V*.sql`이다. 이미 배포한 파일은 고치지 않고 새 번호로 더한다(Flyway가 체크섬으로 막는다).
