import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';

enum HelpdeskStatus {
  newRequest,
  open,
  inProgress,
  closed;

  static HelpdeskStatus parse(String value) => switch (value) {
        'NEW' => HelpdeskStatus.newRequest,
        'OPEN' => HelpdeskStatus.open,
        'IN_PROGRESS' => HelpdeskStatus.inProgress,
        'CLOSED' => HelpdeskStatus.closed,
        _ => throw FormatException('Unknown HelpDesk status: $value'),
      };

  String get label => switch (this) {
        HelpdeskStatus.newRequest => 'New',
        HelpdeskStatus.open => 'Open',
        HelpdeskStatus.inProgress => 'In Progress',
        HelpdeskStatus.closed => 'Closed',
      };
}

class HelpdeskCategory {
  const HelpdeskCategory({
    required this.id,
    required this.name,
    required this.subCategories,
  });

  final String id;
  final String name;
  final List<String> subCategories;

  factory HelpdeskCategory.fromJson(Object? value) {
    final json = _requireObject(value, 'HelpDesk category');
    final rawSubcategories = json['subCategories'];
    if (rawSubcategories is! List ||
        rawSubcategories.any((item) => item is! String)) {
      throw const FormatException(
        'Invalid "subCategories" in HelpDesk category.',
      );
    }
    return HelpdeskCategory(
      id: _requireString(json, 'id', 'HelpDesk category'),
      name: _requireString(json, 'name', 'HelpDesk category'),
      subCategories: rawSubcategories.cast<String>(),
    );
  }
}

class HelpdeskAttachment {
  const HelpdeskAttachment({
    required this.url,
    required this.fileName,
    required this.mimeType,
    required this.fileSize,
  });

  final String url;
  final String fileName;
  final String mimeType;
  final int fileSize;

  factory HelpdeskAttachment.fromJson(Object? value) {
    final json = _requireObject(value, 'HelpDesk attachment');
    return HelpdeskAttachment(
      url: _requireString(json, 'url', 'HelpDesk attachment'),
      fileName: _requireString(json, 'fileName', 'HelpDesk attachment'),
      mimeType: _requireString(json, 'mimeType', 'HelpDesk attachment'),
      fileSize: _requireInt(json, 'fileSize', 'HelpDesk attachment'),
    );
  }

  Map<String, Object> toJson() => {
        'url': url,
        'fileName': fileName,
        'mimeType': mimeType,
        'fileSize': fileSize,
      };
}

class HelpdeskEvent {
  const HelpdeskEvent({
    required this.id,
    required this.eventType,
    required this.note,
    required this.actor,
    required this.createdAt,
    required this.attachments,
  });

  final String id;
  final String eventType;
  final String? note;
  final String? actor;
  final DateTime createdAt;
  final List<HelpdeskAttachment> attachments;

  factory HelpdeskEvent.fromJson(Object? value) {
    final json = _requireObject(value, 'HelpDesk event');
    final rawAttachments = json['attachments'];
    if (rawAttachments != null && rawAttachments is! List) {
      throw const FormatException(
        'Invalid "attachments" in HelpDesk event.',
      );
    }
    final createdAtValue = _requireString(json, 'createdAt', 'HelpDesk event');
    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'Invalid "createdAt" in HelpDesk event.',
      );
    }
    return HelpdeskEvent(
      id: _requireString(json, 'id', 'HelpDesk event'),
      eventType: _requireString(json, 'eventType', 'HelpDesk event'),
      note: _optionalString(json, 'note', 'HelpDesk event'),
      actor: _optionalString(json, 'byName', 'HelpDesk event'),
      createdAt: createdAt,
      attachments: (rawAttachments as List? ?? const [])
          .map(HelpdeskAttachment.fromJson)
          .toList(growable: false),
    );
  }
}

class HelpdeskTicket {
  const HelpdeskTicket({
    required this.id,
    required this.ticketNumber,
    required this.requestType,
    required this.categoryId,
    required this.categoryName,
    required this.unitId,
    required this.unitNumber,
    required this.status,
    required this.isUrgent,
    required this.createdAt,
    required this.closedAt,
    required this.closedByRole,
    required this.description,
    required this.subCategory,
    required this.preferredServiceDate,
    required this.serviceTime,
    required this.attachmentUrls,
    required this.feedbackRating,
    required this.feedbackComment,
    required this.events,
  });

  final String id;
  final String ticketNumber;
  final String requestType;
  final String categoryId;
  final String categoryName;
  final String? unitId;
  final String? unitNumber;
  final HelpdeskStatus status;
  final bool isUrgent;
  final DateTime createdAt;
  final DateTime? closedAt;
  final String? closedByRole;
  final String description;
  final String? subCategory;
  final String? preferredServiceDate;
  final String? serviceTime;
  final List<String> attachmentUrls;
  final int? feedbackRating;
  final String? feedbackComment;
  final List<HelpdeskEvent> events;

  factory HelpdeskTicket.fromJson(Object? value) {
    final json = _requireObject(value, 'HelpDesk ticket');
    final rawStatus = _requireString(json, 'status', 'HelpDesk ticket');
    final createdAtValue = _requireString(json, 'createdAt', 'HelpDesk ticket');
    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'Invalid "createdAt" in HelpDesk ticket.',
      );
    }
    final closedAtValue = _optionalString(json, 'closedAt', 'HelpDesk ticket');
    final closedAt =
        closedAtValue == null ? null : DateTime.tryParse(closedAtValue);
    if (closedAtValue != null && closedAt == null) {
      throw const FormatException(
        'Invalid "closedAt" in HelpDesk ticket.',
      );
    }
    final rawAttachmentUrls = json['attachmentUrls'];
    if (rawAttachmentUrls != null &&
        (rawAttachmentUrls is! List ||
            rawAttachmentUrls.any((item) => item is! String))) {
      throw const FormatException(
        'Invalid "attachmentUrls" in HelpDesk ticket.',
      );
    }
    final rawEvents = json['events'];
    if (rawEvents != null && rawEvents is! List) {
      throw const FormatException('Invalid "events" in HelpDesk ticket.');
    }
    final rating = json['feedbackRating'];
    if (rating != null && rating is! num) {
      throw const FormatException(
        'Invalid "feedbackRating" in HelpDesk ticket.',
      );
    }

    return HelpdeskTicket(
      id: _requireString(json, 'id', 'HelpDesk ticket'),
      ticketNumber: _requireString(json, 'ticketNumber', 'HelpDesk ticket'),
      requestType: _requireString(json, 'requestType', 'HelpDesk ticket'),
      categoryId: _requireString(json, 'categoryId', 'HelpDesk ticket'),
      categoryName: _requireString(json, 'categoryName', 'HelpDesk ticket'),
      unitId: _optionalString(json, 'unitId', 'HelpDesk ticket'),
      unitNumber: _optionalString(json, 'unitNumber', 'HelpDesk ticket'),
      status: HelpdeskStatus.parse(rawStatus),
      isUrgent: _requireBool(json, 'isUrgent', 'HelpDesk ticket'),
      createdAt: createdAt,
      closedAt: closedAt,
      closedByRole: _optionalString(json, 'closedByRole', 'HelpDesk ticket'),
      description:
          json['description'] is String ? json['description'] as String : '',
      subCategory: _optionalString(json, 'subCategory', 'HelpDesk ticket'),
      preferredServiceDate:
          _optionalString(json, 'preferredServiceDate', 'HelpDesk ticket'),
      serviceTime: _optionalString(json, 'serviceTime', 'HelpDesk ticket'),
      attachmentUrls: (rawAttachmentUrls as List? ?? const [])
          .cast<String>()
          .toList(growable: false),
      feedbackRating: (rating as num?)?.toInt(),
      feedbackComment:
          _optionalString(json, 'feedbackComment', 'HelpDesk ticket'),
      events: (rawEvents as List? ?? const [])
          .map(HelpdeskEvent.fromJson)
          .toList(growable: false),
    );
  }
}

class HelpdeskException implements Exception {
  const HelpdeskException(this.message);

  final String message;

  @override
  String toString() => message;
}

class HelpdeskRepository {
  HelpdeskRepository({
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

  Future<List<HelpdeskCategory>> loadCategories() async {
    final response = await _request('GET', 'helpdesk/categories');
    return _parseList(
        response, 'helpdesk/categories', HelpdeskCategory.fromJson);
  }

  Future<List<HelpdeskTicket>> loadMyTickets() async {
    final response = await _request('GET', 'helpdesk/tickets/mine');
    return _parseList(
      response,
      'helpdesk/tickets/mine',
      HelpdeskTicket.fromJson,
    );
  }

  Future<HelpdeskTicket> loadMyTicket(String id) async {
    final response = await _request('GET', 'helpdesk/tickets/mine/$id');
    try {
      return HelpdeskTicket.fromJson(response);
    } on FormatException catch (error) {
      throw HelpdeskException(
        'Invalid helpdesk/tickets/mine/$id response: ${error.message}',
      );
    }
  }

  Future<void> createTicket({
    required String requestType,
    required String categoryId,
    required String description,
    required bool isUrgent,
    String? unitId,
    String? subCategory,
    List<String> attachmentUrls = const [],
  }) async {
    final session = await _readResidentSession();
    final requestUnitId = unitId ?? session.profile.unitId;
    if (requestType == 'PERSONAL' && requestUnitId == null) {
      throw const HelpdeskException(
        'A flat must be linked to your resident profile for a personal request.',
      );
    }
    final request = http.Request(
      'POST',
      ApiConfig.endpoint('helpdesk/tickets', baseUrl: _baseUrl),
    )
      ..headers.addAll(_headers(session.accessToken))
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode({
        'requestType': requestType,
        'categoryId': categoryId,
        if (requestType == 'PERSONAL' && requestUnitId != null)
          'unitId': requestUnitId,
        'description': description,
        'isUrgent': isUrgent,
        if (subCategory != null && subCategory.isNotEmpty)
          'subCategory': subCategory,
        if (attachmentUrls.isNotEmpty) 'attachmentUrls': attachmentUrls,
      });
    await _sendRequest(request);
  }

  Future<void> updateStatus({
    required String id,
    required String status,
    required String note,
  }) async {
    await _request(
      'PATCH',
      'helpdesk/tickets/$id/status',
      body: {'status': status, 'note': note},
    );
  }

  Future<void> addComment({
    required String id,
    required String note,
    List<HelpdeskAttachment> attachments = const [],
  }) async {
    await _request(
      'POST',
      'helpdesk/tickets/$id/comments',
      body: {
        'note': note,
        'audience': 'RESIDENT',
        if (attachments.isNotEmpty)
          'attachments': attachments.map((item) => item.toJson()).toList(),
      },
    );
  }

  Future<void> markMessagesRead(String id) async {
    await _request('POST', 'helpdesk/tickets/$id/messages/read');
  }

  Future<void> submitFeedback({
    required String id,
    required int rating,
    String? comment,
  }) async {
    await _request(
      'POST',
      'helpdesk/tickets/$id/feedback',
      body: {
        'rating': rating,
        if (comment != null && comment.trim().isNotEmpty)
          'comment': comment.trim(),
      },
    );
  }

  Future<HelpdeskAttachment> uploadAttachment(PlatformFile file) async {
    final session = await _readResidentSession();
    try {
      final fileSize = await file.length();
      if (fileSize == null) {
        throw const HelpdeskException(
          'The selected file could not be opened. Please choose it again.',
        );
      }

      final signUri = ApiConfig.endpoint(
        'uploads/sign',
        baseUrl: _baseUrl,
      ).replace(queryParameters: {'folder': 'haventria/helpdesk/attachments'});
      final signatureResponse = await _sendRequest(
        http.Request('POST', signUri)
          ..headers.addAll(_headers(session.accessToken)),
      );
      final signature = _requireObject(
        signatureResponse,
        'Cloudinary upload signature',
      );
      final cloudName =
          _requireString(signature, 'cloudName', 'upload signature');
      final apiKey = _requireString(signature, 'apiKey', 'upload signature');
      final timestamp = signature['timestamp'];
      if (timestamp is! num) {
        throw const HelpdeskException(
          'The server returned an invalid upload signature.',
        );
      }
      final uploadSignature =
          _requireString(signature, 'signature', 'upload signature');
      final folder = _requireString(signature, 'folder', 'upload signature');
      final mimeType = _mimeType(file.name);
      final resourceType = mimeType.startsWith('image/')
          ? 'image'
          : mimeType.startsWith('video/')
              ? 'video'
              : 'raw';
      final uploadUri = Uri.https(
        'api.cloudinary.com',
        '/v1_1/$cloudName/$resourceType/upload',
      );
      final request = http.MultipartRequest('POST', uploadUri)
        ..fields.addAll({
          'api_key': apiKey,
          'timestamp': timestamp.toString(),
          'signature': uploadSignature,
          'folder': folder,
        })
        ..files.add(http.MultipartFile(
          'file',
          file.xFile.openRead(),
          fileSize,
          filename: file.name,
        ));

      final uploadResponse = await _sendRequest(request);
      final uploadResult =
          _requireObject(uploadResponse, 'Cloudinary response');
      final uploadedUrl =
          _requireString(uploadResult, 'secure_url', 'Cloudinary response');

      return HelpdeskAttachment(
        url: uploadedUrl,
        fileName: file.name,
        mimeType: mimeType,
        fileSize: fileSize,
      );
    } on FileSystemException {
      throw const HelpdeskException(
        'Could not read the selected file. Please choose it again.',
      );
    } on FormatException catch (error) {
      throw HelpdeskException(
        'Invalid file upload response: ${error.message}',
      );
    }
  }

  Future<Object?> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async {
    final session = await _readResidentSession();
    final request = http.Request(
      method,
      ApiConfig.endpoint(path, baseUrl: _baseUrl),
    )..headers.addAll(_headers(session.accessToken));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _sendRequest(request);
  }

  Future<Object?> _sendRequest(http.BaseRequest request) async {
    late final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 30)),
      );
    } on TimeoutException {
      throw const HelpdeskException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const HelpdeskException(
        'Could not connect to HelpDesk. Check your connection.',
      );
    }

    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw const HelpdeskException(
            'The server returned an invalid HelpDesk response.',
          );
        }
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HelpdeskException(_errorMessage(decoded, response.statusCode));
    }
    return decoded;
  }

  List<T> _parseList<T>(
    Object? value,
    String endpoint,
    T Function(Object?) parseItem,
  ) {
    if (value is! List) {
      throw HelpdeskException('The server returned invalid $endpoint data.');
    }
    final result = <T>[];
    for (var index = 0; index < value.length; index++) {
      try {
        result.add(parseItem(value[index]));
      } on FormatException catch (error) {
        throw HelpdeskException(
          'Invalid $endpoint response at item ${index + 1}: ${error.message}',
        );
      }
    }
    return result;
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const HelpdeskException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const HelpdeskException(
          'HelpDesk is available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw HelpdeskException(error.message);
    }
  }

  Map<String, String> _headers(String accessToken) => {
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      };

  String _errorMessage(Object? response, int statusCode) {
    if (response is Map<String, dynamic>) {
      final message = response['message'];
      if (message is String && message.isNotEmpty) return message;
      if (message is List) {
        final messages = message.whereType<String>().toList();
        if (messages.isNotEmpty) return messages.join(', ');
      }
    }
    return 'Could not complete the HelpDesk request ($statusCode).';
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

int _requireInt(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is int) return value;
  throw FormatException('Invalid "$key" in $context; expected an integer.');
}

bool _requireBool(Map<String, dynamic> json, String key, String context) {
  final value = json[key];
  if (value is bool) return value;
  throw FormatException('Invalid "$key" in $context; expected a boolean.');
}

String _mimeType(String name) {
  final extension = name.split('.').last.toLowerCase();
  return switch (extension) {
    'png' => 'image/png',
    'jpg' || 'jpeg' => 'image/jpeg',
    'gif' => 'image/gif',
    'webp' => 'image/webp',
    'heic' => 'image/heic',
    'mp4' => 'video/mp4',
    'mov' => 'video/quicktime',
    'pdf' => 'application/pdf',
    'txt' => 'text/plain',
    _ => 'application/octet-stream',
  };
}
