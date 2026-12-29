import '../../data/society_admin_api.dart';
import 'pet_agreement_models.dart';

class PetAgreementRepository {
  PetAgreementRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<List<PetAgreementVersion>> loadVersions() async {
    final decoded = await _api.get('pet-agreement/versions');
    if (decoded is! List) {
      throw const SocietyAdminApiException(
        'The server returned an invalid pet agreement version list.',
      );
    }
    try {
      return decoded.map(PetAgreementVersion.fromJson).toList(growable: false);
    } on FormatException catch (error) {
      throw SocietyAdminApiException(
        'The server returned invalid pet agreement data: ${error.message}',
      );
    }
  }

  Future<void> createDraft({
    required String version,
    required String title,
    required String agreementText,
  }) async {
    await _api.post('pet-agreement/versions', {
      'version': version,
      'title': title,
      'agreementText': agreementText,
    });
  }

  Future<void> updateDraft({
    required String version,
    required String title,
    required String agreementText,
  }) async {
    await _api.patch('pet-agreement/versions/draft', {
      'version': version,
      'title': title,
      'agreementText': agreementText,
    });
  }

  Future<void> publishDraft() async {
    await _api.post('pet-agreement/versions/draft/publish', {});
  }

  Future<void> deleteVersion(String id) async {
    await _api.delete('pet-agreement/versions/${Uri.encodeComponent(id)}');
  }

  Future<List<PetAgreementAcceptanceRow>> loadAcceptanceReport(
    String versionId,
  ) async {
    final query = Uri(queryParameters: {'versionId': versionId}).query;
    final decoded = await _api.get('pet-agreement/report/acceptance?$query');
    if (decoded is! List) {
      throw const SocietyAdminApiException(
        'The server returned an invalid pet agreement acceptance report.',
      );
    }
    try {
      return decoded
          .map(PetAgreementAcceptanceRow.fromJson)
          .toList(growable: false);
    } on FormatException catch (error) {
      throw SocietyAdminApiException(
        'The server returned invalid acceptance data: ${error.message}',
      );
    }
  }
}
