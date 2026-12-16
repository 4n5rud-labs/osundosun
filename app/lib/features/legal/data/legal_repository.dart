/// 약관 한 편. [body]는 마크다운(# 제목, ## 소제목, - 목록, 문단)이다.
class LegalDocument {
  const LegalDocument({
    required this.title,
    required this.version,
    required this.body,
  });

  final String title;
  final String version;
  final String body;
}

abstract interface class LegalRepository {
  /// [slug]는 terms 또는 privacy. 로그인 전에도 읽는다(GET /api/v1/legal/{slug}).
  Future<LegalDocument> document(String slug);
}
