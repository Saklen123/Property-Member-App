import '../../parking/data/parking_models.dart';
import '../../pets/data/pet_models.dart';
import '../../staff_manager/data/staff_manager_repository.dart';

class ResidentUnit {
  const ResidentUnit({
    required this.id,
    required this.blockId,
    required this.number,
    required this.displayName,
    required this.floor,
    required this.areaSqft,
    required this.unitType,
    required this.unitCategory,
    required this.blockName,
  });

  final String id;
  final String blockId;
  final String number;
  final String? displayName;
  final int? floor;
  final double? areaSqft;
  final String? unitType;
  final String? unitCategory;
  final String blockName;

  String get identifier {
    final alias = displayName?.trim();
    if (alias?.isNotEmpty == true) return alias!;
    final category = unitCategory?.toUpperCase();
    var normalizedNumber =
        number.trim().replaceFirst(RegExp(r'^[\s—–.·-]+'), '').trim();
    if (category == 'SHOP') {
      normalizedNumber = normalizedNumber
          .replaceFirst(RegExp(r'^shop[\s—–.·-]*', caseSensitive: false), '')
          .trim();
      return normalizedNumber.isEmpty ? 'Shop' : 'Shop-$normalizedNumber';
    }
    if (category == 'OFFICE') {
      normalizedNumber = normalizedNumber
          .replaceFirst(RegExp(r'^office[\s—–.·-]*', caseSensitive: false), '')
          .trim();
      return normalizedNumber.isEmpty ? 'Office' : 'Office-$normalizedNumber';
    }
    normalizedNumber = normalizedNumber
        .replaceFirst(RegExp(r'^[A-Za-z][\s—–.·-]+'), '')
        .trim();
    final block = blockName
        .trim()
        .replaceFirst(RegExp(r'^(block|wing)\s+', caseSensitive: false), '')
        .trim();
    if (block.isEmpty || block == '—') return normalizedNumber;
    return '$block-$normalizedNumber';
  }

  factory ResidentUnit.fromJson(Object? value) {
    final json = _requireObject(value, 'resident unit');
    return ResidentUnit(
      id: _requireString(json, 'id', 'resident unit'),
      blockId: _requireString(json, 'blockId', 'resident unit'),
      number: _requireString(json, 'number', 'resident unit'),
      displayName: _optionalString(json, 'displayName', 'resident unit'),
      floor: _optionalInt(json, 'floor', 'resident unit'),
      areaSqft: _optionalDouble(json, 'areaSqft', 'resident unit'),
      unitType: _optionalString(json, 'unitType', 'resident unit'),
      unitCategory: _optionalString(json, 'unitCategory', 'resident unit'),
      blockName: _requireString(json, 'blockName', 'resident unit'),
    );
  }
}

class ResidentUnitMember {
  const ResidentUnitMember({
    required this.membershipId,
    required this.userId,
    required this.name,
    required this.email,
    required this.phone,
    required this.type,
    required this.approval,
    required this.designation,
    required this.isCommittee,
  });

  final String membershipId;
  final String userId;
  final String name;
  final String email;
  final String? phone;
  final String type;
  final String approval;
  final String? designation;
  final bool isCommittee;

  bool get isFamily => type == 'OWNER_FAMILY' || type == 'TENANT_FAMILY';

  String get relationship => switch (type) {
        'OWNER' => 'Owner',
        'CO_OWNER' => 'Co-owner',
        'OWNER_FAMILY' => 'Owner family',
        'TENANT' => 'Tenant',
        'CO_TENANT' => 'Co-tenant',
        'TENANT_FAMILY' => 'Tenant family',
        _ => type.replaceAll('_', ' ').toLowerCase(),
      };

  factory ResidentUnitMember.fromJson(Object? value) {
    final json = _requireObject(value, 'unit member');
    final memberType = _requireString(json, 'type', 'unit member');
    if (!const {
      'OWNER',
      'CO_OWNER',
      'OWNER_FAMILY',
      'TENANT',
      'CO_TENANT',
      'TENANT_FAMILY',
    }.contains(memberType)) {
      throw FormatException('Unknown unit membership type: $memberType');
    }
    return ResidentUnitMember(
      membershipId: _requireString(json, 'membershipId', 'unit member'),
      userId: _requireString(json, 'userId', 'unit member'),
      name: _requireString(json, 'name', 'unit member'),
      email: _requireString(json, 'email', 'unit member'),
      phone: _optionalString(json, 'phone', 'unit member'),
      type: memberType,
      approval: _requireString(json, 'approval', 'unit member'),
      designation: _optionalString(json, 'designation', 'unit member'),
      isCommittee: _requireBool(json, 'isCommittee', 'unit member'),
    );
  }
}

class ResidentUnitDocument {
  const ResidentUnitDocument({
    required this.id,
    required this.fileName,
    required this.description,
    required this.visibility,
    required this.uploadedByName,
    required this.updatedByName,
    required this.lastAction,
    required this.lastActionAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String fileName;
  final String? description;
  final String visibility;
  final String uploadedByName;
  final String? updatedByName;
  final String lastAction;
  final String? lastActionAt;
  final String createdAt;
  final String updatedAt;

  factory ResidentUnitDocument.fromJson(Object? value) {
    final json = _requireObject(value, 'unit document');
    return ResidentUnitDocument(
      id: _requireString(json, 'id', 'unit document'),
      fileName: _requireString(json, 'fileName', 'unit document'),
      description: _optionalString(json, 'description', 'unit document'),
      visibility: _requireString(json, 'visibility', 'unit document'),
      uploadedByName: _requireString(json, 'uploadedByName', 'unit document'),
      updatedByName: _optionalString(json, 'updatedByName', 'unit document'),
      lastAction: _requireString(json, 'lastAction', 'unit document'),
      lastActionAt: _optionalString(json, 'lastActionAt', 'unit document'),
      createdAt: _requireString(json, 'createdAt', 'unit document'),
      updatedAt: _requireString(json, 'updatedAt', 'unit document'),
    );
  }
}

class ResidentUnitDetails {
  const ResidentUnitDetails({
    required this.unit,
    required this.unitMembers,
    required this.familyMembers,
    required this.slots,
    required this.bikes,
    required this.staff,
    required this.documents,
    required this.pets,
  });

  final ResidentUnit unit;
  final List<ResidentUnitMember> unitMembers;
  final List<ResidentUnitMember> familyMembers;
  final List<ResidentParkingSlot> slots;
  final List<ResidentParkingBike> bikes;
  final List<ResidentStaffMember> staff;
  final List<ResidentUnitDocument> documents;
  final List<ResidentPet> pets;

  int get vehicleCount => slots.length + bikes.length;

  factory ResidentUnitDetails.fromJson(Object? value) {
    final json = _requireObject(value, 'resident unit details');
    final rawUnit = ResidentUnit.fromJson(json['unit']);
    final members = _parseList(
      json['members'],
      ResidentUnitMember.fromJson,
      'unit member',
      field: 'members',
    ).where((member) => member.approval == 'APPROVED').toList();
    final unitMembers = members.where((member) => !member.isFamily).toList();
    final familyMembers = members.where((member) => member.isFamily).toList();

    final vehicleData = _requireObject(json['vehicles'], 'unit vehicles');
    final staff = _parseList(
      json['staff'],
      ResidentStaffMember.fromJson,
      'staff member',
      field: 'staff',
    ).where((member) => member.category == 'RESIDENT_STAFF').toList();
    final rawPets = _requireList(json, 'pets', 'resident unit details');

    return ResidentUnitDetails(
      unit: rawUnit,
      unitMembers: unitMembers,
      familyMembers: familyMembers,
      slots: _parseList(
        vehicleData['slots'],
        ResidentParkingSlot.fromJson,
        'parking slot',
        field: 'vehicles.slots',
      ),
      bikes: _parseList(
        vehicleData['bikes'],
        ResidentParkingBike.fromJson,
        'parking bike',
        field: 'vehicles.bikes',
      ),
      staff: staff,
      documents: _parseList(
        json['documents'],
        ResidentUnitDocument.fromJson,
        'unit document',
        field: 'documents',
      ),
      pets: _parsePets(rawPets),
    );
  }
}

List<ResidentPet> _parsePets(List<dynamic> values) {
  final pets = <ResidentPet>[];
  for (var index = 0; index < values.length; index++) {
    try {
      pets.add(ResidentPet.fromJson(values[index]));
    } on FormatException catch (error) {
      throw FormatException(
        'Invalid pet at item ${index + 1}: ${error.message}',
      );
    }
  }
  return pets;
}

List<T> _parseList<T>(
  Object? value,
  T Function(Object?) parse,
  String context, {
  required String field,
}) {
  if (value is! List) {
    throw FormatException('Invalid "$field"; expected a list.');
  }
  final result = <T>[];
  for (var index = 0; index < value.length; index++) {
    try {
      result.add(parse(value[index]));
    } on FormatException catch (error) {
      throw FormatException(
        'Invalid $context at item ${index + 1}: ${error.message}',
      );
    }
  }
  return result;
}

Map<String, dynamic> _requireObject(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
}

List<dynamic> _requireList(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is List) return value;
  throw FormatException('Invalid "$key" in $context; expected a list.');
}

String _requireString(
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
    'Invalid "$key" in $context; expected a string or null.',
  );
}

bool _requireBool(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is bool) return value;
  throw FormatException('Invalid "$key" in $context; expected a boolean.');
}

int? _optionalInt(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw FormatException('Invalid "$key" in $context; expected a number.');
}

double? _optionalDouble(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null) return null;
  if (value is num) return value.toDouble();
  throw FormatException('Invalid "$key" in $context; expected a number.');
}
