import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 서버가 준 토큰 한 쌍. 서버 TokenPairResponse(accessToken, refreshToken)와 같다.
/// 만료 시각은 들고 있지 않는다. 앱은 401 TOKEN_EXPIRED를 받았을 때만 갱신하므로 시각을 미리 볼 일이 없다.
class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;
}

/// 토큰과 기기 ID를 폰에 저장한다. Spring으로 치면 세션 저장소 인터페이스다.
/// 쓰는 곳: AuthInterceptor(요청마다 토큰을 읽고, 갱신하면 저장), SessionController(로그인, 로그아웃).
abstract interface class TokenStore {
  /// 저장된 토큰. 로그인한 적이 없거나 로그아웃했으면 null.
  Future<AuthTokens?> read();

  /// 메모리에 올려 둔 값을 버리고 폰 저장소에서 다시 읽는다.
  /// 걸음 백그라운드 작업(StepsBackground)이 토큰을 갱신해 저장했을 수 있어서, AuthInterceptor가 401을 받으면 이것으로 읽는다.
  Future<AuthTokens?> reload();

  Future<void> save(AuthTokens tokens);

  /// 로그아웃이나 리프레시 실패 때 토큰만 지운다. 기기 ID는 남긴다.
  Future<void> clear();

  /// 이 폰을 가리키는 ID. 처음 부를 때 만들고 앱을 지우기 전까지 바꾸지 않는다.
  /// 서버는 로그인(deviceId), 푸시 토큰 등록, 기기 상태 보고를 이 값으로 묶는다.
  Future<String> deviceId();
}

/// Android Keystore로 암호화해 저장한다(flutter_secure_storage).
/// SharedPreferences에 두지 않는 이유: 리프레시 토큰은 90일 동안 로그인을 대신하는 값이라, 루팅이나 백업으로 새면 계정을 넘겨주는 것과 같다.
/// 매 요청마다 저장소를 읽지 않게 메모리에 한 번 올려 둔다.
class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  /// 액세스와 리프레시 토큰을 JSON 하나로 묶어 저장하는 키.
  /// 둘을 따로 쓰던 때는 두 번의 쓰기 사이에 앱이 죽으면 새 액세스 토큰과 이미 쓴 리프레시 토큰이 남았다.
  /// 서버는 쓴 리프레시 토큰이 30초 뒤 다시 오면 탈취로 보고 세션을 끊으므로, 부모님이 갑자기 로그아웃되는 원인이 됐다.
  /// 한 번의 쓰기는 다 되거나 안 되거나라, 저장된 두 토큰이 늘 같은 짝이다.
  static const _pairKey = 'auth_tokens';

  /// 예전 버전이 쓰던 키. 처음 읽을 때 [_pairKey]로 옮기고 지운다.
  static const _legacyAccessKey = 'access_token';
  static const _legacyRefreshKey = 'refresh_token';
  static const _deviceKey = 'device_id';

  final FlutterSecureStorage _storage;
  AuthTokens? _cached;
  bool _loaded = false;
  String? _deviceId;

  @override
  Future<AuthTokens?> read() async {
    if (_loaded) {
      return _cached;
    }
    _cached = await _readPair() ?? await _migrateLegacy();
    _loaded = true;
    return _cached;
  }

  Future<AuthTokens?> _readPair() async {
    final raw = await _storage.read(key: _pairKey);
    if (raw == null) {
      return null;
    }
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return AuthTokens(
        accessToken: json['access'] as String,
        refreshToken: json['refresh'] as String,
      );
    } on Object {
      // 깨진 값이면 없는 것으로 본다. 다시 로그인하면 새로 쓴다.
      return null;
    }
  }

  /// 예전 두 키에 있던 토큰을 한 키로 옮긴다. 앱을 업데이트한 사람이 다시 로그인하지 않게 하려는 것이다.
  Future<AuthTokens?> _migrateLegacy() async {
    final access = await _storage.read(key: _legacyAccessKey);
    final refresh = await _storage.read(key: _legacyRefreshKey);
    if (access == null || refresh == null) {
      return null;
    }
    final tokens = AuthTokens(accessToken: access, refreshToken: refresh);
    await _storage.write(key: _pairKey, value: _encode(tokens));
    await _storage.delete(key: _legacyAccessKey);
    await _storage.delete(key: _legacyRefreshKey);
    return tokens;
  }

  static String _encode(AuthTokens tokens) => jsonEncode({
    'access': tokens.accessToken,
    'refresh': tokens.refreshToken,
  });

  @override
  Future<AuthTokens?> reload() {
    _loaded = false;
    return read();
  }

  @override
  Future<void> save(AuthTokens tokens) async {
    _cached = tokens;
    _loaded = true;
    await _storage.write(key: _pairKey, value: _encode(tokens));
  }

  @override
  Future<void> clear() async {
    _cached = null;
    _loaded = true;
    await _storage.delete(key: _pairKey);
    await _storage.delete(key: _legacyAccessKey);
    await _storage.delete(key: _legacyRefreshKey);
  }

  @override
  Future<String> deviceId() async {
    final cached = _deviceId;
    if (cached != null) {
      return cached;
    }
    final saved = await _storage.read(key: _deviceKey);
    if (saved != null) {
      return _deviceId = saved;
    }
    final created = newDeviceId();
    await _storage.write(key: _deviceKey, value: created);
    return _deviceId = created;
  }
}

/// 테스트용. 폰 저장소 없이 메모리에만 둔다.
class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this._tokens]);

  AuthTokens? _tokens;
  final String _deviceId = newDeviceId();

  @override
  Future<AuthTokens?> read() async => _tokens;

  @override
  Future<AuthTokens?> reload() async => _tokens;

  @override
  Future<void> save(AuthTokens tokens) async => _tokens = tokens;

  @override
  Future<void> clear() async => _tokens = null;

  @override
  Future<String> deviceId() async => _deviceId;
}

/// 16바이트 난수를 32자 16진수로. 서버 deviceId 제한(100자)에 넉넉히 들어간다.
String newDeviceId() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
