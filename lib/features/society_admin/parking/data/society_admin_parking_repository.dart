import '../../data/society_admin_api.dart';
import 'society_admin_parking_models.dart';

class SocietyAdminParkingRepository {
  SocietyAdminParkingRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<SocietyAdminParkingData> loadParking() async {
    late final List<SocietyAdminParkingFloor> floors;
    late final List<SocietyAdminParkingSlot> slots;
    late final List<SocietyAdminParkingBike> bikes;

    await Future.wait<void>([
      _loadList(
        'parking/floors',
        SocietyAdminParkingFloor.fromJson,
      ).then<void>((value) => floors = value),
      _loadList(
        'parking/slots/all',
        SocietyAdminParkingSlot.fromJson,
      ).then<void>((value) => slots = value),
      _loadList(
        'parking/bikes/all',
        SocietyAdminParkingBike.fromJson,
      ).then<void>((value) => bikes = value),
    ]);

    return SocietyAdminParkingData(
      floors: floors,
      slots: slots,
      bikes: bikes,
    );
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
