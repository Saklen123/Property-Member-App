import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/network/api_config.dart';
import '../../features/auth/data/auth_models.dart';
import '../../features/auth/data/auth_session_store.dart';

enum ConstructionStatus {
  completed,
  underConstruction,
  pending,
  structure;

  static ConstructionStatus parse(String value) => switch (value) {
        'COMPLETED' || 'COMPLETE' => ConstructionStatus.completed,
        'UNDER_CONSTRUCTION' => ConstructionStatus.underConstruction,
        'PENDING' => ConstructionStatus.pending,
        'STRUCTURE' => ConstructionStatus.structure,
        _ => throw FormatException('Unknown construction status: $value'),
      };

  String get label => switch (this) {
        ConstructionStatus.completed => 'Completed',
        ConstructionStatus.underConstruction => 'Under construction',
        ConstructionStatus.pending => 'Pending',
        ConstructionStatus.structure => 'Structure',
      };
}

class ConstructionBlock {
  const ConstructionBlock({
    required this.id,
    required this.name,
    required this.status,
  });

  final String id;
  final String name;
  final ConstructionStatus status;

  String get displayName {
    final trimmedName = name.trim();
    final lowerName = trimmedName.toLowerCase();
    if (lowerName.startsWith('wing ')) {
      return 'Wing ${trimmedName.substring(5).trim()}';
    }
    if (lowerName.endsWith(' wing')) {
      return 'Wing ${trimmedName.substring(0, trimmedName.length - 5).trim()}';
    }
    return 'Wing $trimmedName';
  }

  factory ConstructionBlock.fromJson(Object? value) {
    final json = _requireObject(value, 'construction block');
    return ConstructionBlock(
      id: _requireString(json, 'id', 'construction block'),
      name: _requireString(json, 'name', 'construction block'),
      status: ConstructionStatus.parse(
        _requireString(json, 'constructionStatus', 'construction block'),
      ),
    );
  }
}

class ConstructionUnit {
  const ConstructionUnit({
    required this.id,
    required this.number,
    required this.blockId,
    required this.blockName,
    required this.status,
    required this.floorId,
    required this.isRefuge,
    required this.isDeleted,
  });

  final String id;
  final String number;
  final String blockId;
  final String blockName;
  final ConstructionStatus status;
  final String? floorId;
  final bool isRefuge;
  final bool isDeleted;

  factory ConstructionUnit.fromJson(Object? value) {
    final json = _requireObject(value, 'construction unit');
    final floorId = json['floorId'];
    if (floorId != null && floorId is! String) {
      throw const FormatException(
        'Invalid "floorId" in construction unit; expected a string or null.',
      );
    }
    final isRefuge = json['isRefuge'];
    if (isRefuge is! bool) {
      throw const FormatException(
        'Invalid "isRefuge" in construction unit; expected a boolean.',
      );
    }
    final isDeleted = json['isDeleted'];
    if (isDeleted is! bool) {
      throw const FormatException(
        'Invalid "isDeleted" in construction unit; expected a boolean.',
      );
    }
    return ConstructionUnit(
      id: _requireString(json, 'id', 'construction unit'),
      number: _requireString(json, 'number', 'construction unit'),
      blockId: _requireString(json, 'blockId', 'construction unit'),
      blockName: _requireString(json, 'blockName', 'construction unit'),
      status: ConstructionStatus.parse(
        _requireString(json, 'constructionStatus', 'construction unit'),
      ),
      floorId: floorId as String?,
      isRefuge: isRefuge,
      isDeleted: isDeleted,
    );
  }
}

class ConstructionFloor {
  const ConstructionFloor({
    required this.id,
    required this.blockId,
    required this.code,
    required this.label,
    required this.status,
    required this.sortOrder,
    required this.isRefuge,
    required this.unitCount,
    required this.percentage,
  });

  final String id;
  final String? blockId;
  final String code;
  final String label;
  final ConstructionStatus status;
  final int sortOrder;
  final bool isRefuge;
  final int unitCount;
  final int percentage;

  factory ConstructionFloor.fromJson(Object? value) {
    final json = _requireObject(value, 'construction floor');
    final blockId = json['blockId'];
    if (blockId != null && blockId is! String) {
      throw const FormatException(
        'Invalid "blockId" in construction floor; expected a string or null.',
      );
    }
    final sortOrder = _requireInt(json, 'sortOrder', 'construction floor');
    final isRefuge = json['isRefuge'];
    if (isRefuge is! bool) {
      throw const FormatException(
        'Invalid "isRefuge" in construction floor; expected a boolean.',
      );
    }
    return ConstructionFloor(
      id: _requireString(json, 'id', 'construction floor'),
      blockId: blockId as String?,
      code: _requireString(json, 'code', 'construction floor'),
      label: _requireString(json, 'label', 'construction floor'),
      status: ConstructionStatus.parse(
        _requireString(json, 'constructionStatus', 'construction floor'),
      ),
      sortOrder: sortOrder,
      isRefuge: isRefuge,
      unitCount: _requireInt(json, 'unitCount', 'construction floor'),
      percentage:
          _requireInt(json, 'constructionPercentage', 'construction floor'),
    );
  }
}

class ConstructionLog {
  const ConstructionLog({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.actor,
    required this.field,
    required this.before,
    required this.after,
    required this.note,
    required this.createdAt,
  });

  final String id;
  final String entityType;
  final String entityId;
  final String? actor;
  final String field;
  final String? before;
  final String? after;
  final String note;
  final DateTime createdAt;

  factory ConstructionLog.fromJson(Object? value) {
    final json = _requireObject(value, 'construction log');

    String? optionalString(String key) {
      final item = json[key];
      if (item == null || item is String) return item as String?;
      throw FormatException('Invalid construction log field "$key".');
    }

    final createdAtValue =
        _requireString(json, 'createdAt', 'construction log');
    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'Invalid "createdAt" in construction log; expected a date.',
      );
    }

    return ConstructionLog(
      id: _requireString(json, 'id', 'construction log'),
      entityType: _requireString(json, 'entityType', 'construction log'),
      entityId: _requireString(json, 'entityId', 'construction log'),
      actor: optionalString('byName'),
      field: _requireString(json, 'field', 'construction log'),
      before: optionalString('before'),
      after: optionalString('after'),
      note: _requireString(json, 'note', 'construction log'),
      createdAt: createdAt,
    );
  }

  String get title => note.isNotEmpty ? note : field;

  String get details {
    final oldValue = before;
    final newValue = after;
    if (oldValue == null || newValue == null) return field;
    return '$field changed from ${_statusLabel(oldValue)} to ${_statusLabel(newValue)}';
  }

  static String _statusLabel(String value) {
    try {
      return ConstructionStatus.parse(value).label;
    } on FormatException {
      return value.replaceAll('_', ' ').toLowerCase();
    }
  }
}

class ConstructionException implements Exception {
  const ConstructionException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ConstructionOverview {
  const ConstructionOverview({
    required this.blocks,
    required this.units,
    required this.floors,
    required this.logs,
    required this.myUnitId,
  });

  final List<ConstructionBlock> blocks;
  final List<ConstructionUnit> units;
  final List<ConstructionFloor> floors;
  final List<ConstructionLog> logs;
  final String? myUnitId;
}

class ConstructionRepository {
  ConstructionRepository({
    http.Client? client,
    AuthSessionStore? sessionStore,
    Uri? baseUrl,
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null,
        _sessionStore = sessionStore ?? SecureAuthSessionStore(),
        _baseUrl = baseUrl ?? Uri.parse(ApiConfig.baseUrl);

  final http.Client _client;
  final bool _ownsClient;
  final AuthSessionStore _sessionStore;
  final Uri _baseUrl;

  Future<ConstructionOverview> load() async {
    final session = await _readSession();
    if (session.profile.family != AuthRoleFamily.resident) {
      throw const ConstructionException(
        'Construction updates are available to resident accounts only.',
      );
    }

    late List<ConstructionBlock> blocks;
    late List<ConstructionUnit> units;
    late List<ConstructionFloor> floors;
    late List<ConstructionLog> logs;

    await Future.wait<void>([
      _getList(
        'construction/blocks',
        session.accessToken,
        ConstructionBlock.fromJson,
      ).then<void>((value) {
        blocks = value;
      }),
      _getList(
        'construction/units',
        session.accessToken,
        ConstructionUnit.fromJson,
      ).then<void>((value) {
        units = value;
      }),
      _getList(
        'construction/floors',
        session.accessToken,
        ConstructionFloor.fromJson,
      ).then<void>((value) {
        floors = value;
      }),
      _getList(
        'construction/logs',
        session.accessToken,
        ConstructionLog.fromJson,
      ).then<void>((value) {
        logs = value;
      }),
    ]);

    return ConstructionOverview(
      blocks: blocks,
      units: units,
      floors: floors,
      logs: logs,
      myUnitId: session.profile.unitId,
    );
  }

  void close() {
    if (_ownsClient) _client.close();
  }

  Future<List<T>> _getList<T>(
    String path,
    String token,
    T Function(Object?) parseItem,
  ) async {
    final endpoint = ApiConfig.endpoint(path, baseUrl: _baseUrl);
    late final http.Response response;

    try {
      response = await _client.get(
        endpoint,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const ConstructionException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const ConstructionException(
        'Could not connect to construction updates. Check your connection.',
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw ConstructionException(
        response.statusCode >= 200 && response.statusCode < 300
            ? 'The server returned an invalid construction response.'
            : 'Could not load construction updates (${response.statusCode}).',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ConstructionException(_errorMessage(decoded, response.statusCode));
    }
    if (decoded is! List) {
      throw const ConstructionException(
        'The server returned an invalid construction response.',
      );
    }

    final items = <T>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        items.add(parseItem(decoded[index]));
      } on FormatException catch (error) {
        throw ConstructionException(
          'Invalid $path response at item ${index + 1}: ${error.message}',
        );
      }
    }
    return items;
  }

  Future<AuthSession> _readSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const ConstructionException(
          'Your session has expired. Please sign in again.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw ConstructionException(error.message);
    }
  }

  String _errorMessage(Object? response, int statusCode) {
    if (response is Map<String, dynamic>) {
      final message = response['message'];
      if (message is String && message.isNotEmpty) return message;
      if (message is List) {
        final messages = message.whereType<String>().toList();
        if (messages.isNotEmpty) return messages.join(', ');
      }
    }
    return 'Could not load construction updates ($statusCode).';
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

int _requireInt(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is int) return value;
  throw FormatException('Invalid "$key" in $context; expected an integer.');
}
