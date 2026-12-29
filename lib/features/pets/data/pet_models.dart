class ResidentPet {
  const ResidentPet({
    required this.id,
    required this.unitId,
    required this.name,
    required this.breed,
    required this.species,
    required this.color,
    required this.gender,
    required this.dob,
    required this.vaccinated,
    required this.info,
    required this.photoUrl,
    required this.photoPublicId,
    required this.vaccinationCertUrl,
    required this.vaccinationCertPublicId,
    required this.adoptionCertUrl,
    required this.adoptionCertPublicId,
    required this.neuterCertUrl,
    required this.neuterCertPublicId,
  });

  final String id;
  final String unitId;
  final String name;
  final String breed;
  final String? species;
  final String? color;
  final String? gender;
  final String? dob;
  final bool vaccinated;
  final String? info;
  final String? photoUrl;
  final String? photoPublicId;
  final String? vaccinationCertUrl;
  final String? vaccinationCertPublicId;
  final String? adoptionCertUrl;
  final String? adoptionCertPublicId;
  final String? neuterCertUrl;
  final String? neuterCertPublicId;

  factory ResidentPet.fromJson(Object? value) {
    final json = _requireObject(value, 'pet');
    final gender = _optionalString(json, 'gender', 'pet');
    if (gender != null && gender != 'MALE' && gender != 'FEMALE') {
      throw FormatException('Unknown pet gender: $gender');
    }
    final dob = _optionalString(json, 'dob', 'pet');
    if (dob != null && DateTime.tryParse(dob) == null) {
      throw const FormatException('Invalid "dob" in pet.');
    }
    final vaccinated = json['vaccinated'];
    if (vaccinated is! bool) {
      throw const FormatException(
        'Invalid "vaccinated" in pet; expected a boolean.',
      );
    }
    return ResidentPet(
      id: _requireString(json, 'id', 'pet'),
      unitId: _requireString(json, 'unitId', 'pet'),
      name: _requireString(json, 'name', 'pet'),
      breed: _requireString(json, 'breed', 'pet'),
      species: _optionalString(json, 'species', 'pet'),
      color: _optionalString(json, 'color', 'pet'),
      gender: gender,
      dob: dob,
      vaccinated: vaccinated,
      info: _optionalString(json, 'info', 'pet'),
      photoUrl: _optionalString(json, 'photoUrl', 'pet'),
      photoPublicId: _optionalString(json, 'photoPublicId', 'pet'),
      vaccinationCertUrl: _optionalString(json, 'vaccinationCertUrl', 'pet'),
      vaccinationCertPublicId:
          _optionalString(json, 'vaccinationCertPublicId', 'pet'),
      adoptionCertUrl: _optionalString(json, 'adoptionCertUrl', 'pet'),
      adoptionCertPublicId:
          _optionalString(json, 'adoptionCertPublicId', 'pet'),
      neuterCertUrl: _optionalString(json, 'neuterCertUrl', 'pet'),
      neuterCertPublicId: _optionalString(json, 'neuterCertPublicId', 'pet'),
    );
  }
}

class ResidentUnitPets {
  const ResidentUnitPets({
    required this.unitId,
    required this.unitLabel,
    required this.pets,
    this.members = const [],
  });

  final String unitId;
  final String unitLabel;
  final List<ResidentPet> pets;
  final List<ResidentPetUnitMember> members;

  factory ResidentUnitPets.fromJson(Object? value) {
    final json = _requireObject(value, 'resident unit details');
    final unit = _requireObject(json['unit'], 'resident unit');
    final rawPets = json['pets'];
    if (rawPets is! List) {
      throw const FormatException(
        'Invalid "pets" in resident unit details; expected a list.',
      );
    }
    final rawMembers = json['members'];
    if (rawMembers != null && rawMembers is! List) {
      throw const FormatException(
        'Invalid "members" in resident unit details; expected a list.',
      );
    }
    final category = _optionalString(unit, 'unitCategory', 'resident unit');
    final number = _optionalString(unit, 'number', 'resident unit') ?? '';
    final displayName =
        _optionalString(unit, 'displayName', 'resident unit')?.trim();
    final blockName =
        _optionalString(unit, 'blockName', 'resident unit')?.trim();
    final block = blockName
        ?.replaceFirst(RegExp(r'^(block|wing)\s+', caseSensitive: false), '')
        .trim();
    final unitLabel = displayName?.isNotEmpty == true
        ? displayName!
        : switch (category?.toUpperCase()) {
            'SHOP' => number.isEmpty ? 'Shop' : 'Shop · $number',
            'OFFICE' => number.isEmpty ? 'Office' : 'Office · $number',
            _ => [
                if (block?.isNotEmpty == true) 'Block $block',
                if (number.isNotEmpty) 'Unit $number',
              ].join(' · '),
          };
    final pets = <ResidentPet>[];
    for (var index = 0; index < rawPets.length; index++) {
      try {
        pets.add(ResidentPet.fromJson(rawPets[index]));
      } on FormatException catch (error) {
        throw FormatException(
          'Invalid pet at item ${index + 1}: ${error.message}',
        );
      }
    }
    final members = <ResidentPetUnitMember>[];
    for (var index = 0; index < (rawMembers?.length ?? 0); index++) {
      try {
        members.add(ResidentPetUnitMember.fromJson(rawMembers![index]));
      } on FormatException catch (error) {
        throw FormatException(
          'Invalid member at item ${index + 1}: ${error.message}',
        );
      }
    }
    return ResidentUnitPets(
      unitId: _requireString(unit, 'id', 'resident unit'),
      unitLabel: unitLabel.isEmpty ? '—' : unitLabel,
      pets: pets,
      members: members,
    );
  }
}

class ResidentPetUnitMember {
  const ResidentPetUnitMember({required this.name, required this.type});

  final String name;
  final String type;

  factory ResidentPetUnitMember.fromJson(Object? value) {
    final json = _requireObject(value, 'resident unit member');
    return ResidentPetUnitMember(
      name: _requireString(json, 'name', 'resident unit member'),
      type: _requireString(json, 'type', 'resident unit member'),
    );
  }
}

class ResidentPetAgreementStatus {
  const ResidentPetAgreementStatus({
    required this.enablePetOption,
    required this.hasPublishedAgreement,
    required this.acceptedCurrentVersion,
    required this.hasPreviouslyAcceptedOlderVersion,
    required this.unitId,
    this.agreementVersionId,
    this.agreementVersion,
    this.agreementTitle,
    this.agreementHtml,
    this.updatedAt,
    this.acceptedAt,
  });

  final bool enablePetOption;
  final bool hasPublishedAgreement;
  final bool acceptedCurrentVersion;
  final bool hasPreviouslyAcceptedOlderVersion;
  final String unitId;
  final String? agreementVersionId;
  final String? agreementVersion;
  final String? agreementTitle;
  final String? agreementHtml;
  final String? updatedAt;
  final String? acceptedAt;

  factory ResidentPetAgreementStatus.fromJson(
    Object? value, {
    required String unitId,
  }) {
    final json = _requireObject(value, 'pet agreement status');
    return ResidentPetAgreementStatus(
      enablePetOption:
          _requireBool(json, 'enablePetOption', 'pet agreement status'),
      hasPublishedAgreement:
          _requireBool(json, 'hasPublishedAgreement', 'pet agreement status'),
      acceptedCurrentVersion:
          _requireBool(json, 'acceptedCurrentVersion', 'pet agreement status'),
      hasPreviouslyAcceptedOlderVersion: _requireBool(
        json,
        'hasPreviouslyAcceptedOlderVersion',
        'pet agreement status',
      ),
      unitId: unitId,
      agreementVersionId:
          _optionalString(json, 'agreementVersionId', 'pet agreement status'),
      agreementVersion:
          _optionalString(json, 'agreementVersion', 'pet agreement status'),
      agreementTitle:
          _optionalString(json, 'agreementTitle', 'pet agreement status'),
      agreementHtml:
          _optionalString(json, 'agreementHtml', 'pet agreement status'),
      updatedAt:
          _optionalString(json, 'agreementUpdatedAt', 'pet agreement status'),
      acceptedAt: _optionalString(json, 'acceptedAt', 'pet agreement status'),
    );
  }

  ResidentPetAgreementStatus withAcceptance(String acceptedAt) =>
      ResidentPetAgreementStatus(
        enablePetOption: enablePetOption,
        hasPublishedAgreement: hasPublishedAgreement,
        acceptedCurrentVersion: true,
        hasPreviouslyAcceptedOlderVersion: false,
        unitId: unitId,
        agreementVersionId: agreementVersionId,
        agreementVersion: agreementVersion,
        agreementTitle: agreementTitle,
        agreementHtml: agreementHtml,
        updatedAt: updatedAt,
        acceptedAt: acceptedAt,
      );
}

Map<String, dynamic> _requireObject(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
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
      'Invalid "$key" in $context; expected a string or null.');
}
