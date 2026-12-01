import 'dart:typed_data';

class ResidentManagedFile {
  const ResidentManagedFile({
    required this.id,
    required this.fileName,
    required this.fileUrl,
    required this.filePublicId,
    required this.description,
    required this.createdAt,
    required this.updatedAt,
    required this.uploadedByName,
    required this.uploadedByUserId,
    required this.updatedByName,
    required this.lastAction,
    required this.visibility,
    this.folderName,
  });

  final String id;
  final String fileName;
  final String fileUrl;
  final String filePublicId;
  final String? description;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String uploadedByName;
  final String uploadedByUserId;
  final String? updatedByName;
  final String lastAction;
  final String visibility;
  final String? folderName;

  bool get isImage {
    final path = Uri.tryParse(fileUrl)?.path ?? fileUrl;
    return RegExp(r'\.(png|jpe?g|gif|webp)$', caseSensitive: false)
        .hasMatch(path);
  }

  bool get isPdf =>
      fileName.toLowerCase().endsWith('.pdf') ||
      fileUrl.toLowerCase().split('?').first.endsWith('.pdf');

  factory ResidentManagedFile.fromJson(Object? value) {
    final json = _object(value, 'resident file');
    final lastAction = _string(json, 'lastAction', 'resident file');
    if (!const {'uploaded', 'updated', 'deleted'}.contains(lastAction)) {
      throw FormatException('Unknown resident file action: $lastAction');
    }
    return ResidentManagedFile(
      id: _string(json, 'id', 'resident file'),
      fileName: _string(json, 'fileName', 'resident file'),
      fileUrl: _string(json, 'fileUrl', 'resident file'),
      filePublicId: _string(json, 'filePublicId', 'resident file'),
      description: _optionalString(json, 'description', 'resident file'),
      createdAt: _date(json, 'createdAt', 'resident file'),
      updatedAt: _date(json, 'updatedAt', 'resident file'),
      uploadedByName: _string(json, 'uploadedByName', 'resident file'),
      uploadedByUserId: _string(json, 'uploadedByUserId', 'resident file'),
      updatedByName: _optionalString(json, 'updatedByName', 'resident file'),
      lastAction: lastAction,
      visibility: _string(json, 'visibility', 'resident file'),
      folderName: _optionalString(json, 'folderName', 'resident file'),
    );
  }
}

class ResidentFileActivityLog {
  const ResidentFileActivityLog({
    required this.id,
    required this.fileName,
    required this.action,
    required this.actorName,
    required this.createdAt,
  });

  final String id;
  final String? fileName;
  final String action;
  final String? actorName;
  final DateTime createdAt;

  factory ResidentFileActivityLog.fromJson(Object? value) {
    final json = _object(value, 'file activity log');
    return ResidentFileActivityLog(
      id: _string(json, 'id', 'file activity log'),
      fileName: _optionalString(json, 'fileName', 'file activity log'),
      action: _string(json, 'action', 'file activity log'),
      actorName: _optionalString(json, 'actorName', 'file activity log'),
      createdAt: _date(json, 'createdAt', 'file activity log'),
    );
  }
}

class ResidentFileActivityResult {
  const ResidentFileActivityResult({
    required this.logs,
    required this.total,
    required this.page,
    required this.limit,
  });

  final List<ResidentFileActivityLog> logs;
  final int total;
  final int page;
  final int limit;

  factory ResidentFileActivityResult.fromJson(Object? value) {
    final json = _object(value, 'file activity response');
    return ResidentFileActivityResult(
      logs: _list(
        json['logs'],
        ResidentFileActivityLog.fromJson,
        'file activity logs',
      ),
      total: _int(json, 'total', 'file activity response'),
      page: _int(json, 'page', 'file activity response'),
      limit: _int(json, 'limit', 'file activity response'),
    );
  }
}

class ResidentManagedFileDownload {
  const ResidentManagedFileDownload({
    required this.bytes,
    required this.fileName,
    required this.contentType,
  });

  final Uint8List bytes;
  final String fileName;
  final String contentType;
}

List<T> _list<T>(
  Object? value,
  T Function(Object?) parse,
  String context,
) {
  if (value is! List) throw FormatException('Expected a list for $context.');
  return value.map(parse).toList(growable: false);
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

int _int(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw FormatException('Invalid "$key" in $context; expected a number.');
}

DateTime _date(Map<String, dynamic> json, String key, String context) {
  final value = DateTime.tryParse(_string(json, key, context));
  if (value == null) throw FormatException('Invalid "$key" in $context.');
  return value;
}
