class RegistrationSociety {
  const RegistrationSociety({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;

  factory RegistrationSociety.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected a society object.');
    }
    return RegistrationSociety(
      id: _requiredString(value, 'id'),
      name: _requiredString(value, 'name'),
    );
  }
}

class RegistrationUnit {
  const RegistrationUnit({
    required this.id,
    required this.number,
    required this.displayName,
    required this.unitCategory,
    required this.blockName,
    required this.occupied,
  });

  final String id;
  final String number;
  final String? displayName;
  final String unitCategory;
  final String? blockName;
  final bool occupied;

  String get label {
    final alias = displayName?.trim();
    if (alias?.isNotEmpty == true) return alias!;

    final normalizedNumber =
        number.trim().replaceFirst(RegExp(r'^[\s—–.·-]+'), '').trim();
    final category = unitCategory.toUpperCase();
    if (category == 'SHOP') {
      final shopNumber = normalizedNumber
          .replaceFirst(RegExp(r'^shop[\s—–.·-]*', caseSensitive: false), '')
          .trim();
      return shopNumber.isEmpty ? 'Shop' : 'Shop-$shopNumber';
    }
    if (category == 'OFFICE') {
      final officeNumber = normalizedNumber
          .replaceFirst(
            RegExp(r'^office[\s—–.·-]*', caseSensitive: false),
            '',
          )
          .trim();
      return officeNumber.isEmpty ? 'Office' : 'Office-$officeNumber';
    }

    final flatNumber = normalizedNumber
        .replaceFirst(RegExp(r'^[A-Za-z][\s—–.·-]+'), '')
        .trim();
    final block = blockName
        ?.trim()
        .replaceFirst(RegExp(r'^(block|wing)\s+', caseSensitive: false), '')
        .trim();
    return block?.isNotEmpty == true ? '$block-$flatNumber' : flatNumber;
  }

  factory RegistrationUnit.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected a unit object.');
    }
    final occupied = value['occupied'];
    if (occupied is! bool) {
      throw const FormatException('Unit is missing a valid occupied flag.');
    }
    return RegistrationUnit(
      id: _requiredString(value, 'id'),
      number: _requiredString(value, 'number'),
      displayName: _optionalString(value, 'displayName'),
      unitCategory: _requiredString(value, 'unitCategory'),
      blockName: _optionalString(value, 'blockName'),
      occupied: occupied,
    );
  }
}

class ResidentRegistrationResult {
  const ResidentRegistrationResult({
    required this.membershipId,
    required this.userId,
  });

  final String membershipId;
  final String userId;

  factory ResidentRegistrationResult.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected a registration result object.');
    }
    return ResidentRegistrationResult(
      membershipId: _requiredString(value, 'membershipId'),
      userId: _requiredString(value, 'userId'),
    );
  }
}

String _requiredString(Map<String, dynamic> value, String key) {
  final result = value[key];
  if (result is String && result.isNotEmpty) return result;
  throw FormatException('Registration response is missing "$key".');
}

String? _optionalString(Map<String, dynamic> value, String key) {
  final result = value[key];
  if (result == null || result is String) return result as String?;
  throw FormatException('Registration field "$key" must be a string or null.');
}
