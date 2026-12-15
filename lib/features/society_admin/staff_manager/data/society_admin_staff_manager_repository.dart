import '../../data/society_admin_api.dart';
import '../../units_users/data/units_users_models.dart';
import 'staff_manager_models.dart';

class SocietyAdminStaffManagerRepository {
  SocietyAdminStaffManagerRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<List<SocietyAdminStaffMember>> loadMembers(
    SocietyAdminStaffCategory category,
  ) =>
      _loadList(
        'staff-manager/members?category=${category.apiValue}',
        SocietyAdminStaffMember.fromJson,
      );

  Future<List<SocietyAdminUnit>> loadUnits() =>
      _loadList('units', SocietyAdminUnit.fromJson);

  Future<void> saveMember({
    String? id,
    required Map<String, Object?> values,
  }) async {
    if (id == null) {
      await _api.post('staff-manager/members', values);
    } else {
      await _api.patch('staff-manager/members/$id', values);
    }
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
