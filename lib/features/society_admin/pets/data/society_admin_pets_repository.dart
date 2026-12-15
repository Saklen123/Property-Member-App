import '../../../pets/data/pet_models.dart';
import '../../data/society_admin_api.dart';

class SocietyAdminRegisteredPet {
  const SocietyAdminRegisteredPet({
    required this.pet,
    required this.ownerName,
    required this.residenceAddress,
  });

  final ResidentPet pet;
  final String ownerName;
  final String residenceAddress;

  factory SocietyAdminRegisteredPet.fromJson(Object? value) {
    final json = _object(value, 'registered pet');
    return SocietyAdminRegisteredPet(
      pet: ResidentPet.fromJson(json),
      ownerName: _string(json, 'ownerName', 'registered pet'),
      residenceAddress: _string(json, 'residenceAddress', 'registered pet'),
    );
  }
}

class SocietyAdminPetsRepository {
  SocietyAdminPetsRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<List<SocietyAdminRegisteredPet>> loadPets() async {
    final decoded = await _api.get('pets');
    if (decoded is! List) {
      throw const SocietyAdminApiException(
        'The server returned invalid registered pet data.',
      );
    }

    final pets = <SocietyAdminRegisteredPet>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        pets.add(SocietyAdminRegisteredPet.fromJson(decoded[index]));
      } on FormatException catch (error) {
        throw SocietyAdminApiException(
          'Invalid registered pet response at item ${index + 1}: '
          '${error.message}',
        );
      }
    }
    return List.unmodifiable(pets);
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
