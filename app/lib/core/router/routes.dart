/// 화면 경로. 캔버스 보드 이름을 주석으로 붙여서 디자인과 맞춰 보기 쉽게 했다.
abstract final class Routes {
  // 1. 처음 들어올 때
  static const start = '/start'; // 1-1 시작
  static const familyChoice = '/start/choose'; // 1-1b 가족 만들기 또는 들어가기 고르기
  static const createFamily = '/start/create'; // 1-2 가족 만들기
  static const inviteFamily = '/start/invite'; // 1-3 가족 초대
  static const inviteFromSettings =
      '/start/invite?from=settings'; // 1-3을 설정에서 열 때
  static const joinLink = '/start/join'; // 1-4 초대 링크 붙여넣기

  /// 초대 링크(https://osondoson.togetherbros.uk/i/{token})를 눌러 앱이 열렸을 때 오는 경로.
  /// 안드로이드 App Links가 링크의 경로 부분(/i/{token})을 그대로 넘겨준다.
  static String inviteLink(String token) => '/i/$token';
  static const joinProfile = '/start/join/profile'; // 1-5 본명과 동의
  static const onboardingNicknames = '/start/nicknames'; // 1-6 가족 호칭 정하기
  static const permission = '/start/permission'; // 1-7 알림과 걸음 수 허용

  // 2. 홈 (탭)
  static const home = '/home'; // 2-1, 2-7 홈
  static const statusPicker = '/status/edit'; // 2-2 내 상태 바꾸기
  static const familyStatus = '/status'; // 2-3 지금 우리 가족
  static const dailyPick = '/pick'; // 2-4 오늘의 한 명 고르기
  static String dailyPickResult(String dateKey) =>
      '/pick/result/$dateKey'; // 2-5
  static const pickHistory = '/pick/history'; // 2-6 지난 결과
  static const notifications = '/notifications'; // 2-8 알림함
  static const notificationSettings = '/settings/notifications'; // 2-9

  // 3. 캘린더 (탭)
  static const calendar = '/calendar'; // 3-1
  static String eventDetail(String id) => '/calendar/event/$id'; // 3-2
  static const eventAdd = '/calendar/new'; // 3-3
  static String eventEdit(String id) => '/calendar/event/$id/edit'; // 3-4
  static const calendarShare = '/settings/calendar-share'; // 3-7
  static const anniversaries = '/anniversaries'; // 3-8
  static const anniversaryAdd = '/anniversaries/new'; // 3-9
  static String anniversaryEdit(String id) =>
      '/anniversaries/$id/edit'; // 3-9b 기념일 고치기
  static const wishlist = '/wishlist'; // 3-10
  static String wishDetail(String id) => '/wishlist/$id'; // 3-11
  static const wishAdd = '/wishlist/new'; // 3-12
  static String wishEdit(String id) => '/wishlist/$id/edit'; // 3-12b 위시 고치기

  // 4. 앨범 (탭)
  static const album = '/album'; // 4-1, 4-2, 4-3
  static const folderNew = '/album/folder/new'; // 4-4
  static String folderDetail(String id) => '/album/folder/$id'; // 4-5
  static String photoDetail(String id) => '/photo/$id'; // 4-6
  static String photoComments(String id) => '/photo/$id/comments'; // 4-7
  static const photoUpload = '/album/upload'; // 4-9
  static const dailyPhotos = '/album/daily'; // 4-14 오늘의 한 장 모음
  static const bucketList = '/bucket'; // 4-10
  static String bucketDetail(String id) => '/bucket/$id'; // 4-11
  static const bucketAdd = '/bucket/new'; // 4-12
  static String bucketEdit(String id) => '/bucket/$id/edit'; // 4-12b 버킷 고치기
  static String bucketDone(String id) => '/bucket/$id/done'; // 4-13

  // 5. 전체 (탭)
  static const more = '/more'; // 5-1
  static const steps = '/steps'; // 5-2
  static const stepGoal = '/steps/settings'; // 5-3
  static const memoBoard = '/memo'; // 5-4
  static String memoView(String id) => '/memo/$id'; // 5-5, 5-6
  static const memoNew = '/memo/new'; // 5-7
  static String memoEdit(String id) => '/memo/$id/edit'; // 5-7
  static const pollList = '/poll'; // 5-9
  static String poll(String id) => '/poll/$id'; // 5-10
  static const pollCreate = '/poll/new'; // 5-11
  static const settings = '/settings'; // 5-13
  static const familyName = '/settings/family-name'; // 5-14
  static const myProfile = '/settings/profile'; // 5-15
  static const textSize = '/settings/text-size'; // 5-16
  static const members = '/settings/members'; // 5-17
  static const accountDelete = '/settings/delete-account'; // 5-18
  static const export = '/settings/export'; // 5-19 전체 내려받기
  static String legal(String slug) => '/legal/$slug'; // 5-20 약관 보기
  static const nicknames = '/settings/nicknames'; // 1-6을 설정에서 다시 열 때

  // 실패 화면
  static const updateRequired = '/update-required';
}
