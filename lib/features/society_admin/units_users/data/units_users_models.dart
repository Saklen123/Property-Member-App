class SocietyAdminBlock {
  const SocietyAdminBlock({required this.id, required this.name});

  final String id;
  final String name;

  factory SocietyAdminBlock.fromJson(Object? value) {
    final json = _requireObject(value, 'block');
    return SocietyAdminBlock(
      id: _requiredString(json, 'id', 'block'),
      name: _requiredString(json, 'name', 'block'),
    );
  }
}

class SocietyAdminUnitMember {
  const SocietyAdminUnitMember({
    required this.membershipId,
    required this.name,
    required this.type,
    required this.approval,
  });

  final String membershipId;
  final String name;
  final String type;
  final String approval;

  factory SocietyAdminUnitMember.fromJson(Object? value) {
    final json = _requireObject(value, 'unit member');
    return SocietyAdminUnitMember(
      membershipId: _requiredString(json, 'membershipId', 'unit member'),
      name: _requiredString(json, 'name', 'unit member'),
      type: _requiredString(json, 'type', 'unit member'),
      approval: _requiredString(json, 'approval', 'unit member'),
    );
  }
}

class SocietyAdminUnit {
  const SocietyAdminUnit({
    required this.id,
    required this.blockId,
    required this.blockName,
    required this.number,
    required this.floor,
    required this.areaSqft,
    required this.unitType,
    required this.unitCategory,
    required this.owners,
  });

  final String id;
  final String blockId;
  final String blockName;
  final String number;
  final int? floor;
  final num? areaSqft;
  final String? unitType;
  final String unitCategory;
  final List<SocietyAdminUnitMember> owners;

  String get label => '$blockName · $number';

  factory SocietyAdminUnit.fromJson(Object? value) {
    final json = _requireObject(value, 'unit');
    final rawOwners = json['owners'];
    if (rawOwners is! List) {
      throw const FormatException('Unit is missing its members list.');
    }

    return SocietyAdminUnit(
      id: _requiredString(json, 'id', 'unit'),
      blockId: _requiredString(json, 'blockId', 'unit'),
      blockName: _requiredString(json, 'blockName', 'unit'),
      number: _requiredString(json, 'number', 'unit'),
      floor: _optionalInt(json, 'floor', 'unit'),
      areaSqft: _optionalNum(json, 'areaSqft', 'unit'),
      unitType: _optionalString(json, 'unitType', 'unit'),
      unitCategory: _requiredString(json, 'unitCategory', 'unit'),
      owners: rawOwners.map(SocietyAdminUnitMember.fromJson).toList(
            growable: false,
          ),
    );
  }
}

class SocietyAdminResident {
  const SocietyAdminResident({
    required this.membershipId,
    required this.userId,
    required this.name,
    required this.email,
    required this.phone,
    required this.unitNumber,
    required this.blockName,
    required this.type,
    required this.approval,
    required this.intercom,
    required this.designation,
    required this.isCommittee,
  });

  final String membershipId;
  final String userId;
  final String name;
  final String email;
  final String? phone;
  final String unitNumber;
  final String blockName;
  final String type;
  final String approval;
  final String? intercom;
  final String? designation;
  final bool isCommittee;

  String get unitLabel => '$blockName · $unitNumber';

  factory SocietyAdminResident.fromJson(Object? value) {
    final json = _requireObject(value, 'resident');
    final isCommittee = json['isCommittee'];
    if (isCommittee is! bool) {
      throw const FormatException(
        'Resident is missing a valid committee flag.',
      );
    }
    return SocietyAdminResident(
      membershipId: _requiredString(json, 'membershipId', 'resident'),
      userId: _requiredString(json, 'userId', 'resident'),
      name: _requiredString(json, 'name', 'resident'),
      email: _requiredString(json, 'email', 'resident'),
      phone: _optionalString(json, 'phone', 'resident'),
      unitNumber: _requiredString(json, 'unitNumber', 'resident'),
      blockName: _requiredString(json, 'blockName', 'resident'),
      type: _requiredString(json, 'type', 'resident'),
      approval: _requiredString(json, 'approval', 'resident'),
      intercom: _optionalString(json, 'intercom', 'resident'),
      designation: _optionalString(json, 'designation', 'resident'),
      isCommittee: isCommittee,
    );
  }
}

Map<String, dynamic> _requireObject(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
}

String _requiredString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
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
      'Invalid "$key" in $context; expected a string or null.');
}

int? _optionalInt(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null) return null;
  if (value is int) return value;
  throw FormatException(
      'Invalid "$key" in $context; expected an integer or null.');
}

num? _optionalNum(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null || value is num) return value as num?;
  throw FormatException(
      'Invalid "$key" in $context; expected a number or null.');
}
