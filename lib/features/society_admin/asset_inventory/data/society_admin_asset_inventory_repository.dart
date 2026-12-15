import '../../data/society_admin_api.dart';
import 'society_admin_asset_inventory_models.dart';

class SocietyAdminAssetInventoryRepository {
  SocietyAdminAssetInventoryRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<SocietyAdminAssetInventoryData> loadData() async {
    late final List<SocietyAdminAsset> assets;
    late final List<SocietyAdminStockItem> stockItems;

    await Future.wait<void>([
      _loadList(
        'asset-inventory/assets',
        SocietyAdminAsset.fromJson,
        'assets',
      ).then<void>((value) => assets = value),
      _loadList(
        'asset-inventory/stock',
        SocietyAdminStockItem.fromJson,
        'inventory items',
      ).then<void>((value) => stockItems = value),
    ]);
    return SocietyAdminAssetInventoryData(
      assets: assets,
      stockItems: stockItems,
    );
  }

  Future<List<SocietyAdminAssetService>> loadServices(String assetId) =>
      _loadList(
        'asset-inventory/assets/${Uri.encodeComponent(assetId)}/services',
        SocietyAdminAssetService.fromJson,
        'asset service history',
      );

  Future<List<SocietyAdminStockMovement>> loadMovements(String stockItemId) =>
      _loadList(
        'asset-inventory/stock/${Uri.encodeComponent(stockItemId)}/movements',
        SocietyAdminStockMovement.fromJson,
        'stock movements',
      );

  Future<List<T>> _loadList<T>(
    String path,
    T Function(Object?) parseItem,
    String label,
  ) async {
    final decoded = await _api.get(path);
    if (decoded is! List) {
      throw SocietyAdminApiException(
        'The server returned invalid $label data.',
      );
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
