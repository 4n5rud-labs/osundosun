import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

import '../../../core/config/app_config.dart';
import '../../../core/preferences/last_login.dart';

/// 소셜 로그인으로 받은 ID 토큰. 서버 LoginRequest(idToken, nonce)에 그대로 실린다.
class SocialCredential {
  const SocialCredential({required this.idToken, this.nonce});

  final String idToken;

  /// 로그인을 시작할 때 앱이 만든 난수. ID 토큰 안의 nonce와 같아야 서버가 받아 준다.
  /// null이면 서버가 nonce 검사를 건너뛴다(구글, 아래 설명).
  final String? nonce;
}

/// 카카오나 구글 SDK로 로그인해 OIDC ID 토큰을 받는다. 서버는 이 토큰의 서명을 JWKS로 확인한다(인증 계획 문서).
/// 화면에서 직접 SDK를 부르지 않고 여기를 거치는 이유: 위젯 테스트에서 이 인터페이스만 가짜로 바꾸면 되게 하려고.
/// 쓰는 곳: SessionController.signIn.
abstract interface class SocialLogin {
  /// 사용자가 창을 닫으면 null.
  Future<SocialCredential?> obtain(LoginMethod method);

  /// SDK 쪽 로그인을 끊는다. 쓰는 곳: SessionController.signOut.
  Future<void> signOut();
}

class SdkSocialLogin implements SocialLogin {
  bool _googleReady = false;

  @override
  Future<SocialCredential?> obtain(LoginMethod method) {
    return switch (method) {
      LoginMethod.kakao => _kakao(),
      LoginMethod.google => _google(),
    };
  }

  /// 카카오톡이 깔려 있으면 카카오톡으로, 아니면 카카오계정 웹 로그인으로 한다(카카오 권장 순서).
  /// 카카오톡 로그인이 사용자 취소가 아닌 이유로 실패하면(카톡에 로그인 안 됨 등) 웹 로그인으로 한 번 더 시도한다.
  ///
  /// ID 토큰은 카카오 개발자 콘솔에서 OpenID Connect를 켜야 나온다. 꺼져 있으면 idToken이 null이라 예외를 던진다.
  Future<SocialCredential?> _kakao() async {
    final nonce = _nonce();
    OAuthToken token;
    try {
      if (await isKakaoTalkInstalled()) {
        try {
          token = await UserApi.instance.loginWithKakaoTalk(nonce: nonce);
        } on PlatformException catch (error) {
          if (error.code == 'CANCELED') {
            return null;
          }
          token = await UserApi.instance.loginWithKakaoAccount(nonce: nonce);
        }
      } else {
        token = await UserApi.instance.loginWithKakaoAccount(nonce: nonce);
      }
    } on KakaoClientException catch (error) {
      if (error.reason == ClientErrorCause.cancelled) {
        return null;
      }
      rethrow;
    }
    final idToken = token.idToken;
    if (idToken == null) {
      throw StateError('카카오 OpenID Connect가 꺼져 있어 ID 토큰이 없습니다.');
    }
    return SocialCredential(idToken: idToken, nonce: nonce);
  }

  /// 구글은 Credential Manager로 계정을 고르게 한다.
  /// serverClientId(웹 클라이언트 ID)를 넣어야 ID 토큰의 aud가 웹 클라이언트가 되고, 서버 GOOGLE_CLIENT_IDS와 맞는다.
  ///
  /// nonce를 보내지 않는 이유: google_sign_in 7은 nonce를 initialize에서 한 번만 받는다.
  /// 로그인마다 새 nonce를 만들 수 없으니 고정 nonce를 쓰는 셈이 되어 의미가 없다. 서버는 nonce가 없으면 검사를 건너뛴다.
  Future<SocialCredential?> _google() async {
    final google = GoogleSignIn.instance;
    if (!_googleReady) {
      await google.initialize(serverClientId: AppConfig.googleServerClientId);
      _googleReady = true;
    }
    try {
      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw StateError('구글 ID 토큰이 없습니다. serverClientId를 확인해 주세요.');
      }
      return SocialCredential(idToken: idToken);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      rethrow;
    }
  }

  /// 안 끊으면 다음에 구글 계정 고르기 창이 안 뜨고 지난 계정으로 바로 들어간다.
  @override
  Future<void> signOut() async {
    try {
      await UserApi.instance.logout();
    } catch (_) {
      // 카카오로 로그인하지 않았으면 실패한다. 상관없다.
    }
    try {
      if (_googleReady) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {
      // 위와 같다.
    }
  }

  static String _nonce() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }
}
