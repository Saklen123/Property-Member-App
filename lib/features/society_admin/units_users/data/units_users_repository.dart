import '../../data/society_admin_api.dart';
import 'units_users_models.dart';

class SocietyAdminUnitsUsersRepository {
  SocietyAdminUnitsUsersRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<List<SocietyAdminUnit>> loadUnits() =>
      _loadList('units', SocietyAdminUnit.fromJson);

  Future<List<SocietyAdminBlock>> loadBlocks() =>
      _loadList('blocks', SocietyAdminBlock.fromJson);

  Future<List<SocietyAdminResident>> loadResidents(String status) => _loadList(
        'residents?status=$status',
        SocietyAdminResident.fromJson,
      );

  Future<void> createBlock(String name) async {
    await _api.post('blocks', {'name': name});
  }

  Future<void> createUnit({
    required String blockId,
    required String number,
    required String unitCategory,
    int? floor,
    int? areaSqft,
    String? unitType,
  }) async {
    await _api.post('units', {
      'blockId': blockId,
      'number': number,
      'unitCategory': unitCategory,
      if (floor != null) 'floor': floor,
      if (areaSqft != null) 'areaSqft': areaSqft,
      if (unitType != null && unitType.isNotEmpty) 'unitType': unitType,
    });
  }

  Future<void> updateUnit({
    required String id,
    required String number,
    String? unitCategory,
    int? floor,
    int? areaSqft,
    String? unitType,
  }) async {
    await _api.patch('units/$id', {
      'number': number,
      if (unitCategory != null) 'unitCategory': unitCategory,
      'floor': floor,
      'areaSqft': areaSqft,
      'unitType': unitType,
    });
  }

  Future<void> createResident({
    required String name,
    required String email,
    required String unitId,
    required String type,
    String? phone,
    String? intercom,
  }) async {
    await _api.post('residents', {
      'name': name,
      'email': email,
      'unitId': unitId,
      'type': type,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      if (intercom != null && intercom.isNotEmpty) 'intercom': intercom,
    });
  }

  Future<void> updateResident({
    required String membershipId,
    required String name,
    required String email,
    required String type,
    String? phone,
    String? intercom,
  }) async {
    await _api.patch('residents/$membershipId', {
      'name': name,
      'email': email,
      'type': type,
      'phone': phone,
      'intercom': intercom,
    });
  }

  Future<List<T>> _loadList<T>(
    String path,
    T Function(Object?) parseItem,
  ) async {
    final decoded = await _api.get(path);
    if (decoded is! List) {
      throw SocietyAdminApiException(
        'The server returned invalid $path data.',
      );
    }

    final items = <T>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        items.add(parseItem(decoded[index]));
      } on FormatException catch (error) {
        throw SocietyAdminApiException(
          'Invalid $path response at item ${index + 1}: ${error.message}',
        );
      }
    }
    return List.unmodifiable(items);
  }
}
