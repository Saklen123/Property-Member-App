import '../../data/society_admin_api.dart';
import 'society_admin_community_rules_models.dart';

class SocietyAdminCommunityRulesRepository {
  SocietyAdminCommunityRulesRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<SocietyAdminCommunityRulesData> loadData() async {
    late final List<SocietyAdminCommunityRule> rules;
    late final List<SocietyAdminViolation> openViolations;
    late final List<SocietyAdminViolation> closedViolations;

    await Future.wait<void>([
      _loadList(
        'community-rules/rules',
        SocietyAdminCommunityRule.fromJson,
        'rules',
      ).then<void>((value) => rules = value),
      _loadList(
        'community-rules/violations/open',
        SocietyAdminViolation.fromJson,
        'open violations',
      ).then<void>((value) => openViolations = value),
      _loadList(
        'community-rules/violations/closed',
        SocietyAdminViolation.fromJson,
        'closed violations',
      ).then<void>((value) => closedViolations = value),
    ]);

    return SocietyAdminCommunityRulesData(
      rules: rules,
      violations: List.unmodifiable([...openViolations, ...closedViolations]),
    );
  }

  Future<SocietyAdminRuleDocument> downloadRuleDocument({
    required String ruleId,
    required String documentUrl,
  }) async {
    final response = await _api.getFile(
      'community-rules/${Uri.encodeComponent(ruleId)}/document?inline=true',
    );
    final disposition = response.headers['content-disposition'];
    final filenameMatch = disposition == null
        ? null
        : RegExp(
            r"""filename\*?=(?:UTF-8'')?"?([^";]+)"?""",
            caseSensitive: false,
          ).firstMatch(disposition);
    final pathSegments = Uri.tryParse(documentUrl)
            ?.pathSegments
            .where((segment) => segment.isNotEmpty)
            .toList() ??
        [];
    final fallbackFileName =
        pathSegments.isEmpty ? 'Community rule document' : pathSegments.last;
    return SocietyAdminRuleDocument(
      bytes: response.bodyBytes,
      fileName: filenameMatch == null
          ? Uri.decodeComponent(fallbackFileName)
          : Uri.decodeComponent(filenameMatch.group(1)!),
      contentType: response.headers['content-type']?.split(';').first.trim(),
    );
  }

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
