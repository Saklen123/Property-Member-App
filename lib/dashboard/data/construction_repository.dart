import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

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
    this.completionPercentage,
    this.completedCount,
    this.totalCount,
  });

  final String id;
  final String name;
  final ConstructionStatus status;
  final double? completionPercentage;
  final int? completedCount;
  final int? totalCount;

  String get displayName {
    final trimmedName = name.trim();
    final lowerName = trimmedName.toLowerCase();
    print('lowerName: $lowerName');
    final nameWithoutWing = lowerName.startsWith('wing ')
        ? lowerName.substring(5).trim()
        : lowerName.endsWith(' wing')
            ? lowerName.substring(0, lowerName.length - 5).trim()
            : lowerName;
    if (nameWithoutWing == 'office') return 'Office';
    if (nameWithoutWing == 'shop') return 'Shop';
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
      completionPercentage:
          _optionalNumber(json, 'completionPercentage', 'construction block'),
      completedCount:
          _optionalInt(json, 'completedCount', 'construction block'),
      totalCount: _optionalInt(json, 'totalCount', 'construction block'),
    );
  }
}

class ConstructionProgressCategory {
  const ConstructionProgressCategory({
    required this.completionPercentage,
    required this.completedCount,
    required this.totalCount,
  });

  final double completionPercentage;
  final int completedCount;
  final int totalCount;

  factory ConstructionProgressCategory.fromJson(Object? value) {
    final json = _requireObject(value, 'construction progress category');
    return ConstructionProgressCategory(
      completionPercentage: _requireNumber(
        json,
        'completionPercentage',
        'construction progress category',
      ),
      completedCount:
          _requireInt(json, 'completedCount', 'construction progress category'),
      totalCount:
          _requireInt(json, 'totalCount', 'construction progress category'),
    );
  }
}

class ConstructionProgressWing extends ConstructionProgressCategory {
  const ConstructionProgressWing({
    required this.blockId,
    required this.name,
    required super.completionPercentage,
    required super.completedCount,
    required super.totalCount,
  });

  final String blockId;
  final String name;

  factory ConstructionProgressWing.fromJson(Object? value) {
    final json = _requireObject(value, 'construction progress wing');
    final progress = ConstructionProgressCategory.fromJson(json);
    return ConstructionProgressWing(
      blockId: _requireString(json, 'blockId', 'construction progress wing'),
      name: _requireString(json, 'name', 'construction progress wing'),
      completionPercentage: progress.completionPercentage,
      completedCount: progress.completedCount,
      totalCount: progress.totalCount,
    );
  }
}

class ConstructionFlatProgress {
  const ConstructionFlatProgress({
    required this.unitId,
    required this.status,
    required this.isRefuge,
    required this.completionPercentage,
  });

  final String unitId;
  final ConstructionStatus status;
  final bool isRefuge;
  final double? completionPercentage;

  factory ConstructionFlatProgress.fromJson(Object? value) {
    final json = _requireObject(value, 'flat construction progress');
    final isRefuge = json['isRefuge'];
    if (isRefuge is! bool) {
      throw const FormatException(
        'Invalid "isRefuge" in flat construction progress; '
        'expected a boolean.',
      );
    }
    return ConstructionFlatProgress(
      unitId: _requireString(json, 'unitId', 'flat construction progress'),
      status: ConstructionStatus.parse(
        _requireString(json, 'status', 'flat construction progress'),
      ),
      isRefuge: isRefuge,
      completionPercentage: _optionalNumber(
        json,
        'completionPercentage',
        'flat construction progress',
      ),
    );
  }
}

class ConstructionProgress {
  const ConstructionProgress({
    required this.societyId,
    required this.wings,
    required this.office,
    required this.shop,
    required this.myFlat,
  });

  final String societyId;
  final List<ConstructionProgressWing> wings;
  final ConstructionProgressCategory? office;
  final ConstructionProgressCategory? shop;
  final ConstructionFlatProgress? myFlat;

  factory ConstructionProgress.fromJson(Object? value) {
    final json = _requireObject(value, 'construction progress');
    final wings = json['wings'];
    if (wings is! List) {
      throw const FormatException(
        'Invalid "wings" in construction progress; expected a list.',
      );
    }

    final office = json['office'];
    final shop = json['shop'];
    final myFlat = json['myFlat'];
    return ConstructionProgress(
      societyId: _requireString(json, 'societyId', 'construction progress'),
      wings: [
        for (var index = 0; index < wings.length; index++)
          _parseListItem(
            wings[index],
            'construction progress wing',
            index,
            ConstructionProgressWing.fromJson,
          ),
      ],
      office:
          office == null ? null : ConstructionProgressCategory.fromJson(office),
      shop: shop == null ? null : ConstructionProgressCategory.fromJson(shop),
      myFlat: myFlat == null ? null : ConstructionFlatProgress.fromJson(myFlat),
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

class ConstructionStructure {
  const ConstructionStructure({
    required this.blocks,
    required this.floors,
    required this.units,
    required this.completionPercentage,
  });

  final List<ConstructionBlock> blocks;
  final List<ConstructionFloor> floors;
  final List<ConstructionUnit> units;
  final double completionPercentage;

  factory ConstructionStructure.fromJson(Object? value) {
    final json = _requireObject(value, 'construction structure');

    List<T> parseList<T>(
      String key,
      String context,
      T Function(Object?) parser,
    ) {
      final values = json[key];
      if (values is! List) {
        throw FormatException(
          'Invalid "$key" in construction structure; expected a list.',
        );
      }
      return [
        for (var index = 0; index < values.length; index++)
          _parseListItem(values[index], context, index, parser),
      ];
    }

    return ConstructionStructure(
      blocks: parseList(
        'blocks',
        'construction block',
        ConstructionBlock.fromJson,
      ),
      floors: parseList(
        'floors',
        'construction floor',
        ConstructionFloor.fromJson,
      ),
      units: parseList(
        'units',
        'construction unit',
        ConstructionUnit.fromJson,
      ),
      completionPercentage: _requireNumber(
        json,
        'completionPercentage',
        'construction structure',
      ),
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
    this.documents = const [],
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
  final List<ConstructionDocument> documents;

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
    final rawDocuments = json['documents'] ?? const [];
    if (rawDocuments is! List) {
      throw const FormatException(
        'Invalid "documents" in construction log; expected a list.',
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
      documents: rawDocuments
          .map(ConstructionDocument.fromJson)
          .toList(growable: false),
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

class ConstructionDocument {
  const ConstructionDocument({
    required this.id,
    required this.unitId,
    required this.label,
    required this.fileUrl,
    required this.uploadedByName,
    required this.createdAt,
  });

  final String id;
  final String? unitId;
  final String label;
  final String fileUrl;
  final String? uploadedByName;
  final DateTime createdAt;

  factory ConstructionDocument.fromJson(Object? value) {
    final json = _requireObject(value, 'construction document');
    final unitId = json['unitId'];
    final uploadedByName = json['uploadedByName'];
    if (unitId != null && unitId is! String) {
      throw const FormatException(
        'Invalid "unitId" in construction document; expected a string or null.',
      );
    }
    if (uploadedByName != null && uploadedByName is! String) {
      throw const FormatException(
        'Invalid "uploadedByName" in construction document; '
        'expected a string or null.',
      );
    }
    final createdAtValue =
        _requireString(json, 'createdAt', 'construction document');
    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'Invalid "createdAt" in construction document; expected a date.',
      );
    }
    return ConstructionDocument(
      id: _requireString(json, 'id', 'construction document'),
      unitId: unitId as String?,
      label: _requireString(json, 'label', 'construction document'),
      fileUrl: _requireString(json, 'fileUrl', 'construction document'),
      uploadedByName: uploadedByName as String?,
      createdAt: createdAt,
    );
  }
}

class ConstructionDocumentDownload {
  const ConstructionDocumentDownload({
    required this.bytes,
    required this.fileName,
    required this.contentType,
  });

  final Uint8List bytes;
  final String fileName;
  final String contentType;
}

class ConstructionOverview {
  const ConstructionOverview({
    required this.blocks,
    required this.units,
    required this.floors,
    required this.logs,
    required this.myUnitId,
    required this.societyId,
    required this.progress,
    required this.completionPercentage,
  });

  final List<ConstructionBlock> blocks;
  final List<ConstructionUnit> units;
  final List<ConstructionFloor> floors;
  final List<ConstructionLog> logs;
  final String? myUnitId;
  final String? societyId;
  final List<ConstructionProgress> progress;
  final double? completionPercentage;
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

  Future<ConstructionOverview> load() => _load(societyAdmin: false);

  Future<ConstructionOverview> loadForSocietyAdmin() =>
      _load(societyAdmin: true);

  Future<ConstructionOverview> _load({required bool societyAdmin}) async {
    final session = await _readSession();
    _validateSessionRole(session, societyAdmin: societyAdmin);

    if (societyAdmin) {
      late ConstructionStructure structure;
      late List<ConstructionLog> logs;
      await Future.wait<void>([
        _getObject(
          'construction/structure',
          session.accessToken,
          ConstructionStructure.fromJson,
        ).then<void>((value) {
          structure = value;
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
        blocks: structure.blocks,
        units: structure.units,
        floors: structure.floors,
        logs: logs,
        myUnitId: null,
        societyId: session.profile.societyId,
        progress: const [],
        completionPercentage: structure.completionPercentage,
      );
    }

    late List<ConstructionBlock> blocks;
    late List<ConstructionUnit> units;
    late List<ConstructionFloor> floors;
    late List<ConstructionLog> logs;
    late List<ConstructionProgress> progress;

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
      _getList(
        'construction/progress',
        session.accessToken,
        ConstructionProgress.fromJson,
        queryParameters: session.profile.unitId == null
            ? null
            : {'unitId': session.profile.unitId!},
      ).then<void>((value) {
        progress = value;
      }),
    ]);

    return ConstructionOverview(
      blocks: blocks,
      units: units,
      floors: floors,
      logs: logs,
      myUnitId: societyAdmin ? null : session.profile.unitId,
      societyId: session.profile.societyId,
      progress: progress,
      completionPercentage: null,
    );
  }

  Future<List<ConstructionDocument>> loadDocuments({
    required bool societyAdmin,
  }) async {
    final session = await _readSession();
    _validateSessionRole(session, societyAdmin: societyAdmin);
    return _getList(
      'construction/documents',
      session.accessToken,
      ConstructionDocument.fromJson,
      errorContext: 'construction documents',
    );
  }

  Future<ConstructionDocumentDownload> downloadDocument({
    required ConstructionDocument document,
    required bool societyAdmin,
    bool inline = false,
  }) async {
    final session = await _readSession();
    _validateSessionRole(session, societyAdmin: societyAdmin);
    final uri = ApiConfig.endpoint(
      'construction/documents/${Uri.encodeComponent(document.id)}/download',
      baseUrl: _baseUrl,
    ).replace(queryParameters: {'inline': inline.toString()});
    final request = http.Request('GET', uri)
      ..headers.addAll({
        'Accept': '*/*',
        'Authorization': 'Bearer ${session.accessToken}',
      });

    late final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 45)),
      );
    } on TimeoutException {
      throw const ConstructionException(
        'The document download timed out. Please try again.',
      );
    } on http.ClientException {
      throw const ConstructionException(
        'Could not download the construction document. Check your connection.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      Object? decoded;
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        decoded = null;
      }
      throw ConstructionException(
        _errorMessage(
          decoded,
          response.statusCode,
          fallback: 'Could not download construction document',
        ),
      );
    }

    return ConstructionDocumentDownload(
      bytes: response.bodyBytes,
      fileName: _fileNameFromHeaders(
        response.headers['content-disposition'],
        document.label,
      ),
      contentType:
          response.headers['content-type'] ?? 'application/octet-stream',
    );
  }

  Future<ConstructionDocumentDownload> downloadUpdateDocument({
    required String updateId,
    required ConstructionDocument document,
    required bool societyAdmin,
    bool inline = false,
  }) async {
    final session = await _readSession();
    _validateSessionRole(session, societyAdmin: societyAdmin);
    final uri = ApiConfig.endpoint(
      'construction/updates/${Uri.encodeComponent(updateId)}/documents/'
      '${Uri.encodeComponent(document.id)}',
      baseUrl: _baseUrl,
    ).replace(queryParameters: {'mode': inline ? 'inline' : 'attachment'});
    return _downloadFile(
      uri,
      accessToken: session.accessToken,
      fallbackFileName: document.label,
      errorContext: 'construction update document',
    );
  }

  Future<ConstructionDocumentDownload> downloadUpdateDocumentsZip({
    required String updateId,
    required bool societyAdmin,
  }) async {
    final session = await _readSession();
    _validateSessionRole(session, societyAdmin: societyAdmin);
    final uri = ApiConfig.endpoint(
      'construction/updates/${Uri.encodeComponent(updateId)}/documents/zip',
      baseUrl: _baseUrl,
    );
    return _downloadFile(
      uri,
      accessToken: session.accessToken,
      fallbackFileName: 'construction-update-documents.zip',
      errorContext: 'construction update ZIP',
    );
  }

  void close() {
    if (_ownsClient) _client.close();
  }

  void _validateSessionRole(
    AuthSession session, {
    required bool societyAdmin,
  }) {
    if (societyAdmin) {
      if (session.profile.role != 'SOCIETY_ADMIN') {
        throw const ConstructionException(
          'Construction updates are available to Society Admin accounts only.',
        );
      }
    } else if (session.profile.family != AuthRoleFamily.resident) {
      throw const ConstructionException(
        'Construction updates are available to resident accounts only.',
      );
    }
  }

  Future<List<T>> _getList<T>(
    String path,
    String token,
    T Function(Object?) parseItem, {
    String errorContext = 'construction updates',
    Map<String, String>? queryParameters,
  }) async {
    final decoded = await _getJson(
      path,
      token,
      errorContext: errorContext,
      queryParameters: queryParameters,
    );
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

  Future<T> _getObject<T>(
    String path,
    String token,
    T Function(Object?) parseObject, {
    String errorContext = 'construction updates',
  }) async {
    final decoded = await _getJson(path, token, errorContext: errorContext);
    try {
      return parseObject(decoded);
    } on FormatException catch (error) {
      throw ConstructionException('Invalid $path response: ${error.message}');
    }
  }

  Future<Object?> _getJson(
    String path,
    String token, {
    required String errorContext,
    Map<String, String>? queryParameters,
  }) async {
    var endpoint = ApiConfig.endpoint(path, baseUrl: _baseUrl);
    if (queryParameters != null) {
      endpoint = endpoint.replace(queryParameters: queryParameters);
    }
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
            : 'Could not load $errorContext (${response.statusCode}).',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ConstructionException(
        _errorMessage(
          decoded,
          response.statusCode,
          fallback: 'Could not load $errorContext',
        ),
      );
    }
    return decoded;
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

  String _errorMessage(
    Object? response,
    int statusCode, {
    String fallback = 'Could not load construction updates',
  }) {
    if (response is Map<String, dynamic>) {
      final message = response['message'];
      if (message is String && message.isNotEmpty) return message;
      if (message is List) {
        final messages = message.whereType<String>().toList();
        if (messages.isNotEmpty) return messages.join(', ');
      }
    }
    return '$fallback ($statusCode).';
  }

  String _fileNameFromHeaders(String? disposition, String fallback) {
    if (disposition == null) return fallback;
    final match = RegExp(
      'filename="?([^";]+)"?',
      caseSensitive: false,
    ).firstMatch(disposition);
    final fileName = match?.group(1)?.trim();
    return fileName == null || fileName.isEmpty ? fallback : fileName;
  }

  Future<ConstructionDocumentDownload> _downloadFile(
    Uri uri, {
    required String accessToken,
    required String fallbackFileName,
    required String errorContext,
  }) async {
    final request = http.Request('GET', uri)
      ..headers.addAll({
        'Accept': '*/*',
        'Authorization': 'Bearer $accessToken',
      });

    late final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 45)),
      );
    } on TimeoutException {
      throw const ConstructionException(
        'The construction file download timed out. Please try again.',
      );
    } on http.ClientException {
      throw const ConstructionException(
        'Could not download the construction file. Check your connection.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      Object? decoded;
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        decoded = null;
      }
      throw ConstructionException(
        _errorMessage(
          decoded,
          response.statusCode,
          fallback: 'Could not download $errorContext',
        ),
      );
    }

    return ConstructionDocumentDownload(
      bytes: response.bodyBytes,
      fileName: _fileNameFromHeaders(
        response.headers['content-disposition'],
        fallbackFileName,
      ),
      contentType:
          response.headers['content-type'] ?? 'application/octet-stream',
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

int _requireInt(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is int) return value;
  throw FormatException('Invalid "$key" in $context; expected an integer.');
}

double _requireNumber(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is num && value.isFinite) return value.toDouble();
  throw FormatException('Invalid "$key" in $context; expected a number.');
}

double? _optionalNumber(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null) return null;
  if (value is num && value.isFinite) return value.toDouble();
  throw FormatException('Invalid "$key" in $context; expected a number.');
}

int? _optionalInt(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value == null || value is int) return value as int?;
  throw FormatException('Invalid "$key" in $context; expected an integer.');
}

T _parseListItem<T>(
  Object? value,
  String context,
  int index,
  T Function(Object?) parser,
) {
  try {
    return parser(value);
  } on FormatException catch (error) {
    throw FormatException(
      'Invalid $context at item ${index + 1}: ${error.message}',
    );
  }
}
