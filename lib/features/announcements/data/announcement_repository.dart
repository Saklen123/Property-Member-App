import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';

class AnnouncementAttachment {
  const AnnouncementAttachment({
    required this.url,
    required this.fileName,
    required this.originalName,
    required this.mimeType,
    required this.fileSize,
  });

  final String url;
  final String fileName;
  final String originalName;
  final String mimeType;
  final int fileSize;

  factory AnnouncementAttachment.fromJson(Object? value) {
    final json = _requireObject(value, 'announcement attachment');
    final url = _requireString(json, 'url', 'announcement attachment');
    final fileName = _optionalString(json, 'fileName') ?? _nameFromUrl(url);
    return AnnouncementAttachment(
      url: url,
      fileName: fileName,
      originalName: _optionalString(json, 'originalName') ?? fileName,
      mimeType: _optionalString(json, 'mimeType') ?? 'application/octet-stream',
      fileSize: _parseFileSize(json['fileSize']),
    );
  }

  factory AnnouncementAttachment.fromLegacyUrl(String url) {
    final fileName = _nameFromUrl(url);
    return AnnouncementAttachment(
      url: url,
      fileName: fileName,
      originalName: fileName,
      mimeType: _mimeTypeFromName(fileName),
      fileSize: 0,
    );
  }
}

class ResidentAnnouncement {
  const ResidentAnnouncement({
    required this.id,
    required this.type,
    required this.brief,
    required this.detail,
    required this.status,
    required this.createdByName,
    required this.expiresAt,
    required this.postedAt,
    required this.createdAt,
    required this.attachments,
    required this.attachmentUrls,
  });

  final String id;
  final String type;
  final String brief;
  final String? detail;
  final String status;
  final String createdByName;
  final DateTime? expiresAt;
  final DateTime? postedAt;
  final DateTime createdAt;
  final List<AnnouncementAttachment> attachments;
  final List<String> attachmentUrls;

  List<AnnouncementAttachment> get allAttachments => attachments.isNotEmpty
      ? attachments
      : attachmentUrls.map(AnnouncementAttachment.fromLegacyUrl).toList();

  DateTime get displayDate => postedAt ?? createdAt;

  factory ResidentAnnouncement.fromJson(Object? value) {
    final json = _requireObject(value, 'announcement');
    final rawAttachments = json['attachments'];
    if (rawAttachments != null && rawAttachments is! List) {
      throw const FormatException('Invalid "attachments" in announcement.');
    }
    final rawAttachmentUrls = json['attachmentUrls'];
    if (rawAttachmentUrls != null &&
        (rawAttachmentUrls is! List ||
            rawAttachmentUrls.any((item) => item is! String))) {
      throw const FormatException(
        'Invalid "attachmentUrls" in announcement.',
      );
    }
    final status = _requireString(json, 'status', 'announcement');
    if (!const {
      'DRAFT',
      'PENDING_APPROVAL',
      'ACTIVE',
      'RETIRED',
    }.contains(status)) {
      throw FormatException('Unknown announcement status: $status');
    }

    return ResidentAnnouncement(
      id: _requireString(json, 'id', 'announcement'),
      type: _requireString(json, 'type', 'announcement'),
      brief: _requireString(json, 'brief', 'announcement'),
      detail: _optionalString(json, 'detail'),
      status: status,
      createdByName: _requireString(json, 'createdByName', 'announcement'),
      expiresAt: _optionalDateTime(json, 'expiresAt'),
      postedAt: _optionalDateTime(json, 'postedAt'),
      createdAt: _requireDateTime(json, 'createdAt', 'announcement'),
      attachments: (rawAttachments as List? ?? const [])
          .map(AnnouncementAttachment.fromJson)
          .toList(growable: false),
      attachmentUrls: (rawAttachmentUrls as List? ?? const [])
          .cast<String>()
          .toList(growable: false),
    );
  }
}

class AnnouncementFile {
  const AnnouncementFile({
    required this.bytes,
    required this.contentType,
    required this.fileName,
  });

  final Uint8List bytes;
  final String contentType;
  final String fileName;
}

class AnnouncementException implements Exception {
  const AnnouncementException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AnnouncementRepository {
  AnnouncementRepository({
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

  void close() {
    if (_ownsClient) _client.close();
  }

  Future<List<ResidentAnnouncement>> loadResidentAnnouncements() async {
    final response = await _request('GET', 'announcements/resident');
    if (response is! List) {
      throw const AnnouncementException(
        'The server returned invalid announcements data.',
      );
    }
    final announcements = <ResidentAnnouncement>[];
    for (var index = 0; index < response.length; index++) {
      try {
        announcements.add(ResidentAnnouncement.fromJson(response[index]));
      } on FormatException catch (error) {
        throw AnnouncementException(
          'Invalid announcements response at item ${index + 1}: ${error.message}',
        );
      }
    }
    return announcements;
  }

  Future<ResidentAnnouncement> loadResidentAnnouncement(String id) async {
    final response = await _request(
      'GET',
      'announcements/resident/${Uri.encodeComponent(id)}',
    );
    try {
      return ResidentAnnouncement.fromJson(response);
    } on FormatException catch (error) {
      throw AnnouncementException(
        'Invalid announcement response: ${error.message}',
      );
    }
  }

  Future<AnnouncementFile> downloadAttachment({
    required String announcementId,
    required int index,
    required String fallbackFileName,
  }) async {
    final session = await _readResidentSession();
    final path =
        'announcements/${Uri.encodeComponent(announcementId)}/attachments/$index/download';
    final request = http.Request(
      'GET',
      ApiConfig.endpoint(path, baseUrl: _baseUrl)
          .replace(queryParameters: {'inline': 'true'}),
    )..headers.addAll({
        'Accept': '*/*',
        'Authorization': 'Bearer ${session.accessToken}',
      });

    late final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 45)),
      );
    } on TimeoutException {
      throw const AnnouncementException(
        'The attachment download timed out. Please try again.',
      );
    } on http.ClientException {
      throw const AnnouncementException(
        'Could not download the attachment. Check your connection.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      Object? decodedError;
      try {
        decodedError = jsonDecode(response.body);
      } on FormatException {
        decodedError = null;
      }
      throw AnnouncementException(
        _errorMessage(decodedError, response.statusCode),
      );
    }
    final responseFileName = response.headers['x-file-name'];
    return AnnouncementFile(
      bytes: response.bodyBytes,
      contentType:
          response.headers['content-type'] ?? 'application/octet-stream',
      fileName: responseFileName?.isNotEmpty == true
          ? responseFileName!
          : fallbackFileName,
    );
  }

  Future<Object?> _request(String method, String path) async {
    final session = await _readResidentSession();
    final request = http.Request(
      method,
      ApiConfig.endpoint(path, baseUrl: _baseUrl),
    )..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer ${session.accessToken}',
      });
    late final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 30)),
      );
    } on TimeoutException {
      throw const AnnouncementException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const AnnouncementException(
        'Could not connect to announcements. Check your connection.',
      );
    }

    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw const AnnouncementException(
            'The server returned an invalid announcement response.',
          );
        }
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AnnouncementException(
        _errorMessage(decoded, response.statusCode),
      );
    }
    return decoded;
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const AnnouncementException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const AnnouncementException(
          'Announcements are available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw AnnouncementException(error.message);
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
    return 'Could not load announcements ($statusCode).';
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

String? _optionalString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException('Invalid "$key"; expected a string or null.');
}

int _parseFileSize(Object? value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num &&
      value.isFinite &&
      value == value.truncateToDouble()) {
    return value.toInt();
  }
  if (value is String) {
    final parsed = int.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw const FormatException(
    'Invalid "fileSize" in announcement attachment; expected an integer.',
  );
}

DateTime _requireDateTime(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = DateTime.tryParse(_requireString(json, key, context));
  if (value == null) throw FormatException('Invalid "$key" in $context.');
  return value;
}

DateTime? _optionalDateTime(Map<String, dynamic> json, String key) {
  final value = _optionalString(json, key);
  if (value == null) return null;
  final parsed = DateTime.tryParse(value);
  if (parsed == null) throw FormatException('Invalid "$key" in announcement.');
  return parsed;
}

String _nameFromUrl(String url) {
  final segments = Uri.tryParse(url)?.pathSegments;
  if (segments == null || segments.isEmpty) return 'Attachment';
  final segment = segments.last;
  if (segment.isEmpty) return 'Attachment';
  try {
    return Uri.decodeComponent(segment);
  } on FormatException {
    return segment;
  }
}

String _mimeTypeFromName(String name) =>
    switch (name.toLowerCase().split('.').last) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      _ => 'application/octet-stream',
    };
