import '../../data/society_admin_api.dart';
import 'society_admin_community_forms_models.dart';

class SocietyAdminCommunityFormsRepository {
  SocietyAdminCommunityFormsRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<SocietyAdminCommunityFormsData> loadData() async {
    late final List<SocietyAdminCommunityForm> forms;
    late final List<SocietyAdminCommunityFormDocument> documents;

    await Future.wait<void>([
      _loadList(
        'community-forms',
        SocietyAdminCommunityForm.fromJson,
        'community forms',
      ).then<void>((value) => forms = value),
      _loadList(
        'community-forms/documents/all',
        SocietyAdminCommunityFormDocument.fromJson,
        'community form documents',
      ).then<void>((value) => documents = value),
    ]);

    return SocietyAdminCommunityFormsData(
      forms: forms,
      documents: documents,
    );
  }

  Future<SocietyAdminCommunityFormDetails> loadFormDetails(
    String formId,
  ) async {
    try {
      return SocietyAdminCommunityFormDetails.fromJson(
        await _api.get('community-forms/${Uri.encodeComponent(formId)}'),
      );
    } on FormatException catch (error) {
      throw SocietyAdminApiException(
        'Invalid community form details: ${error.message}',
      );
    }
  }

  Future<List<SocietyAdminCommunityFormResponse>> loadResponses(
    String formId,
  ) =>
      _loadList(
        'community-forms/${Uri.encodeComponent(formId)}/responses',
        SocietyAdminCommunityFormResponse.fromJson,
        'community form responses',
      );

  Future<List<T>> _loadList<T>(
    String path,
    T Function(Object?) parseItem,
    String label,
  ) async {
    final decoded = await _api.get(path);
    if (decoded is! List) {
      throw SocietyAdminApiException(
          'The server returned invalid $label data.');
    }

    final items = <T>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        items.add(parseItem(decoded[index]));
      } on FormatException catch (error) {
        throw SocietyAdminApiException(
          'Invalid $label response at item ${index + 1}: ${error.message}',
        );
      }
    }
    return List.unmodifiable(items);
  }
}
