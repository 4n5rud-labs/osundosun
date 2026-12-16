import '../../../core/api/api_client.dart';
import 'legal_repository.dart';

/// [LegalRepository]의 서버 구현. GET /legal/{slug}는 로그인 없이 열린다(서버 SecurityConfig 공개 경로).
class ApiLegalRepository implements LegalRepository {
  ApiLegalRepository(this._api);

  final ApiClient _api;

  @override
  Future<LegalDocument> document(String slug) async {
    final body = await _api.getJson('/api/v1/legal/$slug');
    return LegalDocument(
      title: body['title'] as String,
      version: body['version'] as String,
      body: body['body'] as String,
    );
  }
}
