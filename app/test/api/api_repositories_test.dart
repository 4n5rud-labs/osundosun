import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osondoson/core/api/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:osondoson/core/api/media_uploader.dart';
import 'package:osondoson/core/api/session.dart';
import 'package:osondoson/core/api/token_store.dart';
import 'package:osondoson/core/data/app_failure.dart';
import 'package:osondoson/core/device/photo_meta.dart';
import 'package:osondoson/core/model/mascot_color.dart';
import 'package:osondoson/features/album/data/album_models.dart';
import 'package:osondoson/features/album/data/api_album_repository.dart';
import 'package:osondoson/features/bucket/data/api_bucket_repository.dart';
import 'package:osondoson/features/family/data/api_family_repository.dart';
import 'package:osondoson/features/calendar/data/api_calendar_repository.dart';
import 'package:osondoson/features/calendar/data/calendar_models.dart';
import 'package:osondoson/features/poll/data/api_poll_repository.dart';
import 'package:osondoson/features/status/data/api_status_repository.dart';
import 'package:osondoson/features/status/data/status_models.dart';

import 'fake_server.dart';

/// API 리포지토리가 서버 DTO 모양의 JSON을 앱 모델로 맞게 옮기는지, 맞는 경로와 본문으로 부르는지 본다.
/// JSON은 서버 dto 패키지의 record 필드 이름을 그대로 옮겨 적었다. 서버 DTO가 바뀌면 여기도 같이 바꾼다.
void main() {
  const familyId = 'f0000000-0000-0000-0000-000000000001';
  const family = '/api/v1/families/$familyId';
  const me = 'u0000000-0000-0000-0000-00000000000a';
  const mom = 'u0000000-0000-0000-0000-00000000000b';

  late FakeServer server;
  late ApiClient api;

  setUp(() {
    server = FakeServer();
    api = buildApiClient(
      store: MemoryTokenStore(
        const AuthTokens(accessToken: 'a', refreshToken: 'r'),
      ),
      onSignedOut: () {},
      baseUrl: 'https://api.test',
      adapter: server,
    );
  });

  test('가족이 아직 없으면 부르기 전에 지워진 내용으로 막는다', () {
    expect(
      () => ApiPollRepository(api, '').polls(),
      throwsA(isA<GoneFailure>()),
    );
    expect(server.calls, isEmpty);
  });

  test('투표: 응답을 옮기고 내 표 전체를 PUT으로 보낸다', () async {
    final poll = {
      'id': 'p1',
      'question': '저녁 뭐 먹을까',
      'multiple': true,
      'allowAdd': false,
      'createdById': mom,
      'createdAt': '2026-11-04T01:00:00Z',
      'deadline': '2026-11-05T12:00:00Z',
      'closed': false,
      'closedAt': null,
      'decidedOptionId': null,
      'memberIds': [me, mom],
      'myOptionIds': ['o1'],
      'options': [
        {
          'id': 'o1',
          'label': '김치찌개',
          'voterIds': [me],
          'addedById': null,
        },
        {'id': 'o2', 'label': '짜장면', 'voterIds': <String>[], 'addedById': me},
      ],
    };
    server.on('PUT $family/polls/p1/votes', (_) => FakeReply.ok(poll));

    final result = await ApiPollRepository(api, familyId).vote('p1', {'o1'});

    expect(result.question, '저녁 뭐 먹을까');
    expect(result.notVotedIds, [mom]);
    expect(result.options[1].addedById, me);
    expect(result.deadline!.isUtc, isFalse);
    expect(server.requests.single.data, {
      'optionIds': ['o1'],
    });
  });

  test('캘린더: 그달 1일부터 말일까지 묻고 enum과 댓글 시각을 옮긴다', () async {
    server.on(
      'GET $family/events',
      (_) => const FakeReply.ok({
        'events': [
          {
            'id': 'e1',
            'title': '할머니 댁',
            'start': '2026-02-14T01:00:00Z',
            'end': null,
            'allDay': false,
            'ownerId': null,
            'location': '부산',
            'repeat': 'YEARLY',
            'reminders': ['DAY_BEFORE', 'THREE_HOURS'],
            'attendance': [
              {'memberId': mom, 'state': 'NOT_GOING'},
            ],
            'comments': [
              {
                'id': 'c1',
                'authorId': mom,
                'body': '기차 끊었어',
                'createdAt': '2026-02-01T00:00:00Z',
              },
            ],
            'busyOnly': false,
          },
        ],
      }),
    );

    final events = await ApiCalendarRepository(
      api,
      familyId,
    ).eventsInMonth(2026, 2);

    expect(server.requests.single.queryParameters, {
      'from': '2026-02-01',
      'to': '2026-02-28',
    });
    final event = events.single;
    expect(event.isFamily, isTrue);
    expect(event.repeat, RepeatRule.yearly);
    expect(event.reminders, [Reminder.dayBefore, Reminder.threeHours]);
    expect(event.attendance.single.state, AttendState.notGoing);
    expect(event.comments.single.text, '기차 끊었어');
  });

  test('상태: 나를 맨 앞에 두고 만료된 상태는 비운다', () async {
    server.on(
      'GET $family/statuses',
      (_) => const FakeReply.ok({
        'statuses': [
          {
            'memberId': mom,
            'options': ['SICK', 'CALL_OK'],
            'note': null,
            'duration': 'TODAY',
            'updatedAt': '2026-11-04T00:00:00Z',
            'expiresAt': '2999-01-01T00:00:00Z',
            'me': false,
          },
          {
            'memberId': me,
            'options': ['WORKING'],
            'note': '회의',
            'duration': 'ONE_HOUR',
            'updatedAt': '2026-11-04T00:00:00Z',
            'expiresAt': '2000-01-01T00:00:00Z',
            'me': true,
          },
        ],
      }),
    );

    final statuses = await ApiStatusRepository(api, familyId).familyStatuses();

    expect(statuses.first.memberId, me);
    expect(statuses.first.options, isEmpty);
    expect(statuses.first.note, isNull);
    expect(statuses.last.options, [StatusOption.sick, StatusOption.callOk]);
    expect(statuses.last.quickReplies, ['괜찮아요?']);
  });

  group('사진 올리기', () {
    late Directory dir;
    late FakeServer storage;
    late MediaUploader uploader;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('osondoson_upload');
      storage = FakeServer();
      uploader = MediaUploader(
        api,
        familyId,
        Dio()..httpClientAdapter = storage,
      );
    });

    tearDown(() => dir.deleteSync(recursive: true));

    test('서명된 주소로 파일을 올리고 mediaId로 사진을 만든 뒤 첫 장을 오늘의 한 장으로 고른다', () async {
      final file = File('${dir.path}/a.jpg')..writeAsBytesSync([1, 2, 3, 4]);
      server.on(
        'POST $family/media/uploads',
        (_) => const FakeReply.ok({
          'mediaId': 'm1',
          'uploadUrl': 'https://r2.test/families/f/m1.jpg?X-Amz-Signature=s',
          'method': 'PUT',
          'headers': {'Content-Type': 'image/jpeg'},
          'expiresAt': '2026-11-04T01:10:00Z',
          'thumbUploadUrl': null,
          'thumbHeaders': null,
        }),
      );
      storage.on('PUT /families/f/m1.jpg', (_) => const FakeReply(200));
      server.on(
        'POST $family/photos',
        (_) => const FakeReply.ok([
          {
            'id': 'ph1',
            'url': 'https://r2.test/full',
            'thumbUrl': 'https://r2.test/thumb',
            'uploaderId': me,
            'takenAt': '2026-11-04T01:00:00Z',
            'caption': '가을',
            'place': null,
            'folderId': null,
            'heartCount': 0,
            'hearted': false,
            'commentCount': 0,
            'mine': true,
          },
        ]),
      );
      server.on('PUT $family/album/today', (_) => const FakeReply.ok({}));

      final photos = await ApiAlbumRepository(
        api,
        uploader,
        familyId,
      ).upload(UploadDraft(filePaths: [file.path], caption: '가을'));

      expect(server.requests.first.data, {
        'contentType': 'image/jpeg',
        'sizeBytes': 4,
      });
      final put = storage.requests.single;
      expect(put.headers['Content-Type'], 'image/jpeg');
      expect(put.headers['Authorization'], isNull);
      expect(server.requests[1].data, {
        'photos': [
          {'mediaId': 'm1', 'caption': '가을'},
        ],
        'folderId': null,
      });
      expect(server.requests[2].data, {'photoId': 'ph1'});
      expect(photos.photos.single.thumbUrl, 'https://r2.test/thumb');
    });

    test('작은 사진과 찍은 때를 같이 올린다', () async {
      final file = File('${dir.path}/c.jpg')..writeAsBytesSync([1, 2, 3]);
      final withMeta = MediaUploader(
        api,
        familyId,
        Dio()..httpClientAdapter = storage,
        _FakeInspector(
          at: DateTime.utc(2025, 8, 15, 3),
          thumb: Uint8List.fromList([7, 7]),
        ),
      );
      server.on(
        'POST $family/media/uploads',
        (_) => const FakeReply.ok({
          'mediaId': 'm3',
          'uploadUrl': 'https://r2.test/m3.jpg',
          'method': 'PUT',
          'headers': {'Content-Type': 'image/jpeg'},
          'expiresAt': '2026-11-04T01:10:00Z',
          'thumbUploadUrl': 'https://r2.test/m3_thumb.jpg',
          'thumbHeaders': {'Content-Type': 'image/jpeg'},
        }),
      );
      storage.on('PUT /m3.jpg', (_) => const FakeReply(200));
      // 작은 사진 올리기가 실패해도 사진 올리기는 이어진다.
      storage.on('PUT /m3_thumb.jpg', (_) => const FakeReply(403));
      server.on('POST $family/photos', (_) => const FakeReply.ok(<Object>[]));

      await ApiAlbumRepository(
        api,
        withMeta,
        familyId,
      ).upload(UploadDraft(filePaths: [file.path]));

      expect(server.requests.first.data, {
        'contentType': 'image/jpeg',
        'sizeBytes': 3,
        'thumbSizeBytes': 2,
      });
      expect(storage.calls, ['PUT /m3.jpg', 'PUT /m3_thumb.jpg']);
      expect(server.requests[1].data, {
        'photos': [
          {
            'mediaId': 'm3',
            'takenAt': '2025-08-15T03:00:00.000Z',
            'caption': null,
          },
        ],
        'folderId': null,
      });
    });

    test('지원하지 않는 형식은 서버에 묻기 전에 막는다', () async {
      final file = File('${dir.path}/a.gif')..writeAsBytesSync([1]);

      await expectLater(
        uploader.upload(file.path),
        throwsA(isA<ValidationFailure>()),
      );
      expect(server.calls, isEmpty);
    });

    test('버킷 해냈어요는 사진을 먼저 올리고 mediaId를 싣는다', () async {
      final file = File('${dir.path}/b.png')..writeAsBytesSync([9, 9]);
      server.on(
        'POST $family/media/uploads',
        (_) => const FakeReply.ok({
          'mediaId': 'm2',
          'uploadUrl': 'https://r2.test/m2.png',
          'method': 'PUT',
          'headers': {'Content-Type': 'image/png'},
          'expiresAt': '2026-11-04T01:10:00Z',
        }),
      );
      storage.on('PUT /m2.png', (_) => const FakeReply(200));
      server.on(
        'POST $family/buckets/b1/complete',
        (_) => const FakeReply.ok({
          'id': 'b1',
          'title': '제주도 가기',
          'proposerId': mom,
          'proposedAt': '2026-01-01T00:00:00Z',
          'withIds': <String>[],
          'when': 'THIS_YEAR',
          'whenNote': null,
          'meTooIds': [mom, me],
          'meToo': true,
          'comments': <Object>[],
          'done': true,
          'doneOn': '2026-11-03',
          'doneNote': '최고',
          'doneById': me,
          'donePhotos': [
            {
              'id': 'ph9',
              'url': 'https://r2.test/t9',
              'takenAt': '2026-11-03T00:00:00Z',
            },
          ],
        }),
      );

      final item = await ApiBucketRepository(
        api,
        uploader,
        familyId,
      ).complete('b1', date: DateTime(2026, 11, 3), photoPaths: [file.path]);

      expect(server.requests.last.data, {
        'doneOn': '2026-11-03',
        'note': null,
        'photoMediaIds': ['m2'],
      });
      expect(item.done, isTrue);
      expect(item.doneAt, DateTime(2026, 11, 3));
      expect(item.donePhotoUrls, ['https://r2.test/t9']);
      expect(item.donePhotoSeeds, hasLength(1));
    });
  });

  test('가족 만들기: 약관 동의, 이름, 가족 순서로 부르고 세션의 가족을 바꾼다', () async {
    server.on(
      'GET /api/v1/me',
      (_) => const FakeReply.ok({
        'id': me,
        'name': null,
        'status': 'ONBOARDING',
        'color': null,
        'consentRequired': true,
      }),
    );
    server.on(
      'GET /api/v1/legal/terms',
      (_) => const FakeReply.ok({'title': '약관', 'version': 't-3', 'body': ''}),
    );
    server.on(
      'GET /api/v1/legal/privacy',
      (_) =>
          const FakeReply.ok({'title': '개인정보', 'version': 'p-2', 'body': ''}),
    );
    server.on('POST /api/v1/me/consents', (_) => const FakeReply(204));
    server.on('PATCH /api/v1/me', (_) => const FakeReply.ok({'id': me}));
    server.on(
      'POST /api/v1/families',
      (_) => const FakeReply(201, {
        'id': familyId,
        'name': '우리 가족',
        'timezone': 'Asia/Seoul',
        'myRole': 'OWNER',
        'members': [
          {
            'userId': me,
            'realName': '민준',
            'nickname': null,
            'color': 'SKY',
            'role': 'OWNER',
            'joinedAt': '2026-11-04T00:00:00Z',
            'me': true,
          },
        ],
      }),
    );
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        initialSessionProvider.overrideWithValue(const Session(signedIn: true)),
      ],
    );
    addTearDown(container.dispose);

    // 테스트 빌드는 서버 주소가 없어(useApi false) provider가 가짜를 주므로 서버 구현을 직접 만든다.
    final repository = ApiFamilyRepository(
      api,
      container.read(sessionProvider.notifier),
      '',
    );
    final created = await repository.createFamily(name: '우리 가족', myName: '민준');

    expect(server.calls, [
      'GET /api/v1/me',
      'GET /api/v1/legal/terms',
      'GET /api/v1/legal/privacy',
      'POST /api/v1/me/consents',
      'PATCH /api/v1/me',
      'POST /api/v1/families',
    ]);
    expect(server.requests[3].data, {
      'termsVersion': 't-3',
      'privacyVersion': 'p-2',
      'ageConfirmed': true,
    });
    expect(created.me.isOwner, isTrue);
    expect(created.me.nickname, '민준');
    expect(created.me.color, MascotColor.sky);
    expect(container.read(sessionProvider).familyId, familyId);
  });

  test('캐릭터 색은 서버 대문자 이름에서 옮긴다', () async {
    expect(MascotColor.values.map((color) => color.name.toUpperCase()), [
      'CORAL',
      'SKY',
      'MINT',
      'YELLOW',
      'LAVENDER',
    ]);
  });

  group('사진 올리기 재시도와 한도', () {
    late Directory dir;
    late FakeServer storage;
    late MediaUploader uploader;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('osondoson_retry');
      storage = FakeServer();
      uploader = MediaUploader(
        api,
        familyId,
        Dio()..httpClientAdapter = storage,
        _FakeInspector(),
      );
    });

    tearDown(() => dir.deleteSync(recursive: true));

    Json plan(String id) => {
      'mediaId': id,
      'uploadUrl': 'https://r2.test/$id.jpg',
      'method': 'PUT',
      'headers': {'Content-Type': 'image/jpeg'},
      'expiresAt': '2026-11-04T01:10:00Z',
    };

    test('중간에 실패하면 다시 시도할 때 이미 올린 장은 건너뛴다', () async {
      final a = File('${dir.path}/a.jpg')..writeAsBytesSync([1]);
      final b = File('${dir.path}/b.jpg')..writeAsBytesSync([2, 2]);
      server.on('POST $family/media/uploads', (_) => FakeReply.ok(plan('m1')));
      server.on('POST $family/media/uploads', (_) => FakeReply.ok(plan('m2')));
      server.on('POST $family/media/uploads', (_) => FakeReply.ok(plan('m3')));
      storage.on('PUT /m1.jpg', (_) => const FakeReply(200));
      storage.on('PUT /m2.jpg', (_) => const FakeReply(503));
      storage.on('PUT /m3.jpg', (_) => const FakeReply(200));
      server.on('POST $family/photos', (_) => const FakeReply.ok(<Object>[]));
      final repository = ApiAlbumRepository(api, uploader, familyId);
      final draft = UploadDraft(
        filePaths: [a.path, b.path],
        asTodayPick: false,
      );

      await expectLater(repository.upload(draft), throwsA(isA<AppFailure>()));
      final progress = <int>[];
      await repository.upload(
        draft,
        onProgress: (done, _) => progress.add(done),
      );

      // 두 번째에는 b만 다시 올린다(m3). a는 처음 올린 m1을 그대로 쓴다.
      expect(storage.calls, ['PUT /m1.jpg', 'PUT /m2.jpg', 'PUT /m3.jpg']);
      expect(server.requests.last.data, {
        'photos': [
          {'mediaId': 'm1', 'caption': null},
          {'mediaId': 'm3', 'caption': null},
        ],
        'folderId': null,
      });
      expect(progress, [0, 1, 2]);
    });

    test('오늘의 한 장 고르기만 실패하면 사진은 올라간 것으로 돌려준다', () async {
      final a = File('${dir.path}/a.jpg')..writeAsBytesSync([1]);
      server.on('POST $family/media/uploads', (_) => FakeReply.ok(plan('m1')));
      storage.on('PUT /m1.jpg', (_) => const FakeReply(200));
      server.on(
        'POST $family/photos',
        (_) => const FakeReply.ok([
          {
            'id': 'ph1',
            'uploaderId': 'u1',
            'takenAt': '2026-11-03T05:00:00Z',
            'url': 'https://r2.test/full',
            'thumbUrl': null,
            'folderId': null,
            'caption': null,
            'place': null,
            'heartCount': 0,
            'hearted': false,
            'commentCount': 0,
            'mine': true,
          },
        ]),
      );
      server.on('PUT $family/album/today', (_) => problem(503, 'DOWN'));

      final result = await ApiAlbumRepository(
        api,
        uploader,
        familyId,
      ).upload(UploadDraft(filePaths: [a.path]));

      expect(result.photos.single.id, 'ph1');
      expect(result.todayPickFailed, isTrue);
    });

    test('30장을 넘기면 서버에 묻기 전에 막는다', () async {
      final paths = [for (var i = 0; i < maxUploadPhotos + 1; i++) 'x$i.jpg'];
      await expectLater(
        ApiAlbumRepository(
          api,
          uploader,
          familyId,
        ).upload(UploadDraft(filePaths: paths)),
        throwsA(isA<ValidationFailure>()),
      );
      expect(server.calls, isEmpty);
    });
  });

  test('날짜 보기는 한 쪽씩 받는다', () async {
    server.on(
      'GET $family/photos',
      (request) => FakeReply.ok({
        'photos': <Object>[],
        'nextCursor': request.uri.queryParameters['cursor'] == null
            ? 'c2'
            : null,
      }),
    );
    final repository = ApiAlbumRepository(
      api,
      MediaUploader(api, familyId),
      familyId,
    );

    final first = await repository.photoPage();
    final second = await repository.photoPage(cursor: first.nextCursor);

    expect(first.nextCursor, 'c2');
    expect(second.nextCursor, isNull);
    expect(server.requests.last.uri.queryParameters['cursor'], 'c2');
  });
}

class _FakeInspector implements PhotoInspector {
  _FakeInspector({this.at, this.thumb});

  final DateTime? at;
  final Uint8List? thumb;

  @override
  Future<DateTime?> takenAt(String path) async => at;

  @override
  Future<Uint8List?> thumbnail(String path) async => thumb;
}
