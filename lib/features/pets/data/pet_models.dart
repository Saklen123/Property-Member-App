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
  const ResidentUnitPets({required this.unitId, required this.pets});

  final String unitId;
  final List<ResidentPet> pets;

  factory ResidentUnitPets.fromJson(Object? value) {
    final json = _requireObject(value, 'resident unit details');
    final unit = _requireObject(json['unit'], 'resident unit');
    final rawPets = json['pets'];
    if (rawPets is! List) {
      throw const FormatException(
        'Invalid "pets" in resident unit details; expected a list.',
      );
    }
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
    return ResidentUnitPets(
      unitId: _requireString(unit, 'id', 'resident unit'),
      pets: pets,
    );
  }
}

Map<String, dynamic> _requireObject(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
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
