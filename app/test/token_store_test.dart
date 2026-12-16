import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osondoson/core/api/token_store.dart';

/// 토큰 두 개는 한 키에 같이 저장한다(쓰는 도중 앱이 죽어도 짝이 어긋나지 않게). 예전 두 키는 처음 읽을 때 옮긴다.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('예전 두 키에 있던 토큰을 한 키로 옮기고 예전 키는 지운다', () async {
    FlutterSecureStorage.setMockInitialValues({
      'access_token': 'a1',
      'refresh_token': 'r1',
    });
    const storage = FlutterSecureStorage();

    final tokens = await SecureTokenStore(storage).read();

    expect(tokens?.accessToken, 'a1');
    expect(tokens?.refreshToken, 'r1');
    expect(await storage.read(key: 'access_token'), isNull);
    expect(await storage.read(key: 'auth_tokens'), isNotNull);
    // 새로 만든 저장소(앱을 다시 켠 것)도 옮긴 값을 읽는다.
    expect((await SecureTokenStore(storage).read())?.refreshToken, 'r1');
  });

  test('저장한 짝을 그대로 다시 읽고, 지우면 비어 있다', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = FlutterSecureStorage();
    final store = SecureTokenStore(storage);

    await store.save(const AuthTokens(accessToken: 'a2', refreshToken: 'r2'));
    expect((await SecureTokenStore(storage).read())?.accessToken, 'a2');

    await store.clear();
    expect(await SecureTokenStore(storage).read(), isNull);
  });
}
