import 'dart:typed_data';

import '../../data/society_admin_api.dart';

class SocietyAdminFileDownload {
  const SocietyAdminFileDownload({
    required this.bytes,
    required this.contentType,
  });

  final Uint8List bytes;
  final String? contentType;
}

class SocietyAdminFileFolder {
  const SocietyAdminFileFolder({
    required this.id,
    required this.name,
    required this.fileCount,
  });

  final String id;
  final String name;
  final int fileCount;

  factory SocietyAdminFileFolder.fromJson(Object? value) {
    final json = _object(value, 'file folder');
    return SocietyAdminFileFolder(
      id: _string(json, 'id', 'file folder'),
      name: _string(json, 'name', 'file folder'),
      fileCount: _int(json, 'fileCount', 'file folder'),
    );
  }
}

class SocietyAdminFileUnit {
  const SocietyAdminFileUnit({
    required this.id,
    required this.number,
    required this.blockName,
    required this.ownerName,
    required this.fileCount,
  });

  final String id;
  final String number;
  final String blockName;
  final String ownerName;
  final int fileCount;

  factory SocietyAdminFileUnit.fromJson(Object? value) {
    final json = _object(value, 'file unit');
    return SocietyAdminFileUnit(
      id: _string(json, 'id', 'file unit'),
      number: _string(json, 'number', 'file unit'),
      blockName: _string(json, 'blockName', 'file unit'),
      ownerName: _string(json, 'ownerName', 'file unit'),
      fileCount: _int(json, 'fileCount', 'file unit'),
    );
  }
}

class SocietyAdminFileRecord {
  const SocietyAdminFileRecord({
    required this.id,
    required this.fileName,
    required this.fileUrl,
    required this.description,
    required this.uploadedByName,
    required this.createdAt,
  });

  final String id;
  final String fileName;
  final String fileUrl;
  final String? description;
  final String uploadedByName;
  final DateTime createdAt;

  factory SocietyAdminFileRecord.fromJson(Object? value) {
    final json = _object(value, 'file');
    return SocietyAdminFileRecord(
      id: _string(json, 'id', 'file'),
      fileName: _string(json, 'fileName', 'file'),
      fileUrl: _string(json, 'fileUrl', 'file'),
      description: _optionalString(json, 'description', 'file'),
      uploadedByName: _string(json, 'uploadedByName', 'file'),
      createdAt: _date(json, 'createdAt', 'file'),
    );
  }
}

class SocietyAdminAdminFilesRepository {
  SocietyAdminAdminFilesRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<List<SocietyAdminFileFolder>> loadFolders(String visibility) =>
      _loadList(
        'admin-files/folders?visibility=$visibility',
        SocietyAdminFileFolder.fromJson,
        '$visibility file folders',
      );

  Future<List<SocietyAdminFileRecord>> loadFolderFiles(String folderId) =>
      _loadList(
        'admin-files/folders/${Uri.encodeComponent(folderId)}/files',
        SocietyAdminFileRecord.fromJson,
        'folder files',
      );

  Future<List<SocietyAdminFileUnit>> loadUnits() => _loadList(
        'admin-files/units',
        SocietyAdminFileUnit.fromJson,
        'file units',
      );

  Future<List<SocietyAdminFileRecord>> loadUnitFiles(String unitId) =>
      _loadList(
        'admin-files/units/${Uri.encodeComponent(unitId)}/files',
        SocietyAdminFileRecord.fromJson,
        'unit files',
      );

  Future<List<SocietyAdminFileFolder>> loadProjectFolders() => _loadList(
        'admin-files/haventria/folders',
        SocietyAdminFileFolder.fromJson,
        'project file folders',
      );

  Future<List<SocietyAdminFileRecord>> loadProjectFolderFiles(
    String folderId,
  ) =>
      _loadList(
        'admin-files/haventria/folders/${Uri.encodeComponent(folderId)}/files',
        SocietyAdminFileRecord.fromJson,
        'project files',
      );

  Future<SocietyAdminFileDownload> downloadFile(
    String fileId, {
    bool projectFile = false,
  }) async {
    final path = projectFile
        ? 'admin-files/haventria/download/${Uri.encodeComponent(fileId)}'
        : 'admin-files/download/${Uri.encodeComponent(fileId)}';
    final response = await _api.getFile('$path?inline=true');
    return SocietyAdminFileDownload(
      bytes: response.bodyBytes,
      contentType: response.headers['content-type']?.split(';').first.trim(),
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

Map<String, dynamic> _object(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
}

String _string(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('Invalid "$key" in $context.');
}

String? _optionalString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException('Invalid "$key" in $context.');
}

int _int(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw FormatException('Invalid "$key" in $context.');
}

DateTime _date(Map<String, dynamic> json, String key, String context) {
  final value = DateTime.tryParse(_string(json, key, context));
  if (value == null) throw FormatException('Invalid "$key" in $context.');
  return value;
}
