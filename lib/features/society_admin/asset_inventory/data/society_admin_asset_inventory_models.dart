class SocietyAdminAsset {
  const SocietyAdminAsset({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    required this.location,
    required this.serialNo,
    required this.make,
    required this.model,
    required this.purchaseDate,
    required this.purchaseCostMinor,
    required this.warrantyExpiresAt,
    required this.condition,
    required this.notes,
    required this.lastServicedOn,
    required this.nextDueOn,
    required this.serviceOverdue,
    required this.warrantyExpired,
  });

  final String id;
  final String code;
  final String name;
  final String? category;
  final String? location;
  final String? serialNo;
  final String? make;
  final String? model;
  final DateTime? purchaseDate;
  final int? purchaseCostMinor;
  final DateTime? warrantyExpiresAt;
  final String condition;
  final String? notes;
  final DateTime? lastServicedOn;
  final DateTime? nextDueOn;
  final bool serviceOverdue;
  final bool warrantyExpired;

  factory SocietyAdminAsset.fromJson(Object? value) {
    final json = _object(value, 'asset');
    return SocietyAdminAsset(
      id: _string(json, 'id', 'asset'),
      code: _string(json, 'code', 'asset'),
      name: _string(json, 'name', 'asset'),
      category: _optionalString(json, 'category', 'asset'),
      location: _optionalString(json, 'location', 'asset'),
      serialNo: _optionalString(json, 'serialNo', 'asset'),
      make: _optionalString(json, 'make', 'asset'),
      model: _optionalString(json, 'model', 'asset'),
      purchaseDate: _optionalDate(json, 'purchaseDate', 'asset'),
      purchaseCostMinor: _optionalInt(json, 'purchaseCostMinor', 'asset'),
      warrantyExpiresAt: _optionalDate(json, 'warrantyExpiresAt', 'asset'),
      condition: _string(json, 'condition', 'asset'),
      notes: _optionalString(json, 'notes', 'asset'),
      lastServicedOn: _optionalDate(json, 'lastServicedOn', 'asset'),
      nextDueOn: _optionalDate(json, 'nextDueOn', 'asset'),
      serviceOverdue: _bool(json, 'serviceOverdue', 'asset'),
      warrantyExpired: _bool(json, 'warrantyExpired', 'asset'),
    );
  }
}

class SocietyAdminAssetService {
  const SocietyAdminAssetService({
    required this.servicedOn,
    required this.costMinor,
    required this.nextDueOn,
    required this.notes,
  });

  final DateTime servicedOn;
  final int? costMinor;
  final DateTime? nextDueOn;
  final String? notes;

  factory SocietyAdminAssetService.fromJson(Object? value) {
    final json = _object(value, 'asset service');
    return SocietyAdminAssetService(
      servicedOn: _date(json, 'servicedOn', 'asset service'),
      costMinor: _optionalInt(json, 'costMinor', 'asset service'),
      nextDueOn: _optionalDate(json, 'nextDueOn', 'asset service'),
      notes: _optionalString(json, 'notes', 'asset service'),
    );
  }
}

class SocietyAdminStockItem {
  const SocietyAdminStockItem({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    required this.unit,
    required this.reorderLevel,
    required this.storeLocation,
    required this.notes,
    required this.balance,
    required this.needsReorder,
  });

  final String id;
  final String code;
  final String name;
  final String? category;
  final String unit;
  final int? reorderLevel;
  final String? storeLocation;
  final String? notes;
  final int balance;
  final bool needsReorder;

  factory SocietyAdminStockItem.fromJson(Object? value) {
    final json = _object(value, 'inventory item');
    return SocietyAdminStockItem(
      id: _string(json, 'id', 'inventory item'),
      code: _string(json, 'code', 'inventory item'),
      name: _string(json, 'name', 'inventory item'),
      category: _optionalString(json, 'category', 'inventory item'),
      unit: _string(json, 'unit', 'inventory item'),
      reorderLevel: _optionalInt(json, 'reorderLevel', 'inventory item'),
      storeLocation: _optionalString(json, 'storeLocation', 'inventory item'),
      notes: _optionalString(json, 'notes', 'inventory item'),
      balance: _int(json, 'balance', 'inventory item'),
      needsReorder: _bool(json, 'needsReorder', 'inventory item'),
    );
  }
}

class SocietyAdminStockMovement {
  const SocietyAdminStockMovement({
    required this.kind,
    required this.movedOn,
    required this.quantity,
    required this.party,
    required this.notes,
  });

  final String kind;
  final DateTime movedOn;
  final int quantity;
  final String? party;
  final String? notes;

  factory SocietyAdminStockMovement.fromJson(Object? value) {
    final json = _object(value, 'stock movement');
    return SocietyAdminStockMovement(
      kind: _string(json, 'kind', 'stock movement'),
      movedOn: _date(json, 'movedOn', 'stock movement'),
      quantity: _int(json, 'quantity', 'stock movement'),
      party: _optionalString(json, 'party', 'stock movement'),
      notes: _optionalString(json, 'notes', 'stock movement'),
    );
  }
}

class SocietyAdminAssetInventoryData {
  const SocietyAdminAssetInventoryData({
    required this.assets,
    required this.stockItems,
  });

  final List<SocietyAdminAsset> assets;
  final List<SocietyAdminStockItem> stockItems;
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

String? _optionalString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException(
    'Invalid "$key" in $context; expected a string or null.',
  );
}

bool _bool(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is bool) return value;
  throw FormatException('Invalid "$key" in $context; expected a boolean.');
}

int _int(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw FormatException('Invalid "$key" in $context; expected an integer.');
}

int? _optionalInt(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    final parsed = int.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw FormatException(
    'Invalid "$key" in $context; expected a number or null.',
  );
}

DateTime _date(Map<String, dynamic> json, String key, String context) {
  final value = DateTime.tryParse(_string(json, key, context));
  if (value == null) throw FormatException('Invalid "$key" in $context.');
  return value;
}

DateTime? _optionalDate(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = _optionalString(json, key, context);
  if (value == null) return null;
  final date = DateTime.tryParse(value);
  if (date == null) throw FormatException('Invalid "$key" in $context.');
  return date;
}
