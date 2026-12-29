class PetAgreementVersion {
  const PetAgreementVersion({
    required this.id,
    required this.version,
    required this.title,
    required this.agreementText,
    required this.status,
    required this.acceptanceCount,
    this.publishedAt,
    this.publishedByName,
    this.publishedByRole,
  });

  final String id;
  final String version;
  final String title;
  final String agreementText;
  final String status;
  final int acceptanceCount;
  final String? publishedAt;
  final String? publishedByName;
  final String? publishedByRole;

  bool get isActive => status == 'ACTIVE';
  bool get isDraft => status == 'DRAFT';

  factory PetAgreementVersion.fromJson(Object? value) {
    final json = _object(value, 'pet agreement version');
    final status = _string(json, 'status', 'pet agreement version');
    if (!const {'DRAFT', 'ACTIVE', 'INACTIVE'}.contains(status)) {
      throw FormatException('Unknown pet agreement status: $status');
    }
    return PetAgreementVersion(
      id: _string(json, 'id', 'pet agreement version'),
      version: _string(json, 'version', 'pet agreement version'),
      title: _string(json, 'title', 'pet agreement version'),
      agreementText: _string(json, 'agreementText', 'pet agreement version'),
      status: status,
      acceptanceCount: _int(json, 'acceptanceCount', 'pet agreement version'),
      publishedAt:
          _optionalString(json, 'publishedAt', 'pet agreement version'),
      publishedByName:
          _optionalString(json, 'publishedByName', 'pet agreement version'),
      publishedByRole:
          _optionalString(json, 'publishedByRole', 'pet agreement version'),
    );
  }
}

class PetAgreementAcceptanceRow {
  const PetAgreementAcceptanceRow({
    required this.userId,
    required this.memberName,
    required this.memberType,
    required this.unitId,
    required this.unitNumber,
    required this.unitLabel,
    required this.status,
    this.blockName,
    this.unitCategory,
    this.acceptedAt,
  });

  final String userId;
  final String memberName;
  final String memberType;
  final String unitId;
  final String unitNumber;
  final String unitLabel;
  final String status;
  final String? blockName;
  final String? unitCategory;
  final String? acceptedAt;

  factory PetAgreementAcceptanceRow.fromJson(Object? value) {
    final json = _object(value, 'pet agreement acceptance');
    final status = _string(json, 'status', 'pet agreement acceptance');
    if (status != 'Accepted' && status != 'Pending') {
      throw FormatException('Unknown pet agreement acceptance status: $status');
    }
    return PetAgreementAcceptanceRow(
      userId: _string(json, 'userId', 'pet agreement acceptance'),
      memberName: _string(json, 'memberName', 'pet agreement acceptance'),
      memberType: _string(json, 'memberType', 'pet agreement acceptance'),
      unitId: _string(json, 'unitId', 'pet agreement acceptance'),
      unitNumber: _string(json, 'unitNumber', 'pet agreement acceptance'),
      unitLabel: _string(json, 'unitLabel', 'pet agreement acceptance'),
      status: status,
      blockName: _optionalString(json, 'blockName', 'pet agreement acceptance'),
      unitCategory:
          _optionalString(json, 'unitCategory', 'pet agreement acceptance'),
      acceptedAt:
          _optionalString(json, 'acceptedAt', 'pet agreement acceptance'),
    );
  }
}

Map<String, dynamic> _object(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
}

String _string(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('Invalid "$key" in $context; expected a string.');
}

String? _optionalString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException(
    'Invalid "$key" in $context; expected a string or null.',
  );
}

int _int(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is int) return value;
  throw FormatException('Invalid "$key" in $context; expected an integer.');
}
