import '../../../amenity_event/data/amenity_event_models.dart';
import '../../data/society_admin_api.dart';
import 'society_admin_amenity_event_models.dart';

class SocietyAdminAmenityEventRepository {
  SocietyAdminAmenityEventRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<SocietyAdminAmenityEventData> loadData() async {
    late final List<ResidentAmenity> amenities;
    late final List<SocietyAdminEvent> events;

    await Future.wait<void>([
      _loadList(
        'amenity/amenities',
        ResidentAmenity.fromJson,
        'amenities',
      ).then<void>((value) => amenities = value),
      _loadList(
        'events',
        SocietyAdminEvent.fromJson,
        'events',
      ).then<void>((value) => events = value),
    ]);

    return SocietyAdminAmenityEventData(
      amenities: amenities,
      events: events,
    );
  }

  Future<List<T>> _loadList<T>(
    String path,
    T Function(Object?) parseItem,
    String label,
  ) async {
    final decoded = await _api.get(path);
    if (decoded is! List) {
      throw SocietyAdminApiException(
          'The server returned invalid $label data.');
    }

    final items = <T>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        items.add(parseItem(decoded[index]));
      } on FormatException catch (error) {
        throw SocietyAdminApiException(
          'Invalid $label response at item ${index + 1}: ${error.message}',
        );
      }
    }
    return List.unmodifiable(items);
  }
}
