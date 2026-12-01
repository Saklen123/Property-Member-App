class ResidentUnit {
  const ResidentUnit({
    required this.unitId,
    required this.unitLabel,
    required this.blockName,
    required this.societyName,
    required this.societyId,
    required this.unitCategory,
    required this.membershipType,
    required this.organizationLogoUrl,
    required this.organizationName,
  });

  final String unitId;
  final String unitLabel;
  final String? blockName;
  final String societyName;
  final String societyId;
  final String? unitCategory;
  final String membershipType;
  final String? organizationLogoUrl;
  final String? organizationName;

  String get title {
    final category = unitCategory?.toUpperCase();
    if (category == 'SHOP') return 'Shop · $unitLabel';
    if (category == 'OFFICE') return 'Office · $unitLabel';
    final block = blockName?.trim();
    return '${block?.isNotEmpty == true ? block : societyName} · Unit $unitLabel';
  }

  factory ResidentUnit.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected a resident unit object.');
    }

    String requiredString(String key) {
      final result = value[key];
      if (result is String && result.isNotEmpty) return result;
      throw FormatException('Resident unit is missing "$key".');
    }

    String? optionalString(String key) {
      final result = value[key];
      if (result == null || result is String) return result as String?;
      throw FormatException(
        'Invalid "$key" in resident unit; expected a string or null.',
      );
    }

    return ResidentUnit(
      unitId: requiredString('unitId'),
      unitLabel: requiredString('unitLabel'),
      blockName: optionalString('blockName'),
      societyName: requiredString('societyName'),
      societyId: requiredString('societyId'),
      unitCategory: optionalString('unitCategory'),
      membershipType: requiredString('membershipType'),
      organizationLogoUrl: optionalString('organizationLogoUrl'),
      organizationName: optionalString('organizationName'),
    );
  }
}

class ResidentUnitsSnapshot {
  const ResidentUnitsSnapshot({
    required this.units,
    required this.activeUnitId,
  });

  final List<ResidentUnit> units;
  final String? activeUnitId;
}
