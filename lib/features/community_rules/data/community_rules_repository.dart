import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'community_rules_models.dart';

class CommunityRulesException implements Exception {
  const CommunityRulesException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class CommunityEvidenceFile {
  const CommunityEvidenceFile({
    required this.name,
    required this.length,
    required this.openRead,
  });

  factory CommunityEvidenceFile.fromPlatformFile(PlatformFile file) =>
      CommunityEvidenceFile(
        name: file.name,
        length: () => file.length(),
        openRead: () => file.xFile.openRead(),
      );

  final String name;
  final Future<int?> Function() length;
  final Stream<List<int>> Function() openRead;
}

class CommunityRulesRepository {
  CommunityRulesRepository({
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

  Future<void> clearSession() async {
    try {
      await _sessionStore.clear();
    } on AuthException catch (error) {
      throw CommunityRulesException(error.message);
    }
  }

  Future<CommunityRulesAcknowledgment> loadAcknowledgment() async {
    final response = await _request(
      'GET',
      'community-rules/resident/acknowledgment',
    );
    try {
      return CommunityRulesAcknowledgment.fromJson(response);
    } on FormatException catch (error) {
      throw CommunityRulesException(
        'Invalid acknowledgment response: ${error.message}',
      );
    }
  }

  Future<List<CommunityRule>> loadActiveRules() async {
    final response = await _request(
      'GET',
      'community-rules/resident/rules',
    );
    return _parseList(response, CommunityRule.fromJson, 'community rules');
  }

  Future<List<CommunityViolation>> loadMyViolations() async {
    final response = await _request(
      'GET',
      'community-rules/resident/my-violations',
    );
    return _parseList(response, CommunityViolation.fromJson, 'violations');
  }

  Future<CommunityRulesAcknowledgment> acknowledgeRules() async {
    final response = await _request(
      'POST',
      'community-rules/resident/acknowledge',
    );
    try {
      return CommunityRulesAcknowledgment.fromJson(response);
    } on FormatException catch (error) {
      throw CommunityRulesException(
        'Invalid acknowledgment response: ${error.message}',
      );
    }
  }

  Future<void> submitObjection({
    required String violationId,
    required String text,
    required List<String> evidenceUrls,
  }) async {
    await _request(
      'POST',
      'community-rules/violations/${Uri.encodeComponent(violationId)}/object',
      body: {
        'text': text,
        if (evidenceUrls.isNotEmpty) 'evidenceUrls': evidenceUrls,
      },
    );
  }

  Future<CommunityRuleDocument> downloadRuleDocument({
    required String ruleId,
    required String documentUrl,
  }) async {
    final session = await _readResidentSession();
    final request = http.Request(
      'GET',
      ApiConfig.endpoint(
        'community-rules/resident/rules/'
        '${Uri.encodeComponent(ruleId)}/download',
        baseUrl: _baseUrl,
      ),
    )..headers.addAll(_headers(session.accessToken));

    final response = await _send(request);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw CommunityRulesException(
        _errorMessage(_decodeError(response.body), response.statusCode),
        statusCode: response.statusCode,
      );
    }
    return CommunityRuleDocument(
      bytes: response.bodyBytes,
      fileName: _fileNameFromHeaders(
        response.headers['content-disposition'],
        documentUrl,
      ),
      contentType:
          response.headers['content-type'] ?? 'application/octet-stream',
    );
  }

  Future<String> uploadObjectionEvidence(CommunityEvidenceFile file) async {
    final session = await _readResidentSession();
    final mimeType = _mimeType(file.name);
    if (!mimeType.startsWith('image/') && mimeType != 'application/pdf') {
      throw CommunityRulesException(
        'Unsupported file type for "${file.name}". Choose an image or PDF.',
      );
    }
    int? size;
    try {
      size = await file.length();
    } on FileSystemException {
      throw const CommunityRulesException(
        'Could not read the selected file. Please choose it again.',
      );
    }
    if (size == null) {
      throw const CommunityRulesException(
        'The selected file could not be opened. Please choose it again.',
      );
    }

    try {
      final signUri =
          ApiConfig.endpoint('uploads/sign', baseUrl: _baseUrl).replace(
        queryParameters: {
          'folder': 'haventria/community-rules/objections',
        },
      );
      final signatureResponse = await _send(
        http.Request('POST', signUri)
          ..headers.addAll(_headers(session.accessToken)),
      );
      if (signatureResponse.statusCode < 200 ||
          signatureResponse.statusCode >= 300) {
        throw CommunityRulesException(
          _errorMessage(
            _decodeError(signatureResponse.body),
            signatureResponse.statusCode,
          ),
          statusCode: signatureResponse.statusCode,
        );
      }
      final signature = _requireObject(
          _decodeJson(signatureResponse.body), 'upload signature');
      final cloudName =
          _requireString(signature, 'cloudName', 'upload signature');
      final apiKey = _requireString(signature, 'apiKey', 'upload signature');
      final timestamp = signature['timestamp'];
      if (timestamp is! num) {
        throw const CommunityRulesException(
          'The server returned an invalid upload signature.',
        );
      }
      final uploadSignature =
          _requireString(signature, 'signature', 'upload signature');
      final folder = _requireString(signature, 'folder', 'upload signature');
      final resourceType = mimeType.startsWith('image/') ? 'image' : 'raw';
      final uploadRequest = http.MultipartRequest(
        'POST',
        Uri.https(
          'api.cloudinary.com',
          '/v1_1/$cloudName/$resourceType/upload',
        ),
      )
        ..fields.addAll({
          'api_key': apiKey,
          'timestamp': timestamp.toString(),
          'signature': uploadSignature,
          'folder': folder,
        })
        ..files.add(
          http.MultipartFile(
            'file',
            file.openRead(),
            size,
            filename: file.name,
          ),
        );
      final uploadResponse = await _send(uploadRequest);
      if (uploadResponse.statusCode < 200 || uploadResponse.statusCode >= 300) {
        throw CommunityRulesException(
          _errorMessage(
            _decodeError(uploadResponse.body),
            uploadResponse.statusCode,
          ),
        );
      }
      final result =
          _requireObject(_decodeJson(uploadResponse.body), 'upload response');
      final url = _requireString(result, 'secure_url', 'upload response');
      if (Uri.tryParse(url)?.scheme != 'https') {
        throw const CommunityRulesException(
          'The upload service returned an invalid file URL.',
        );
      }
      return url;
    } on FileSystemException {
      throw const CommunityRulesException(
        'Could not read the selected file. Please choose it again.',
      );
    } on FormatException catch (error) {
      throw CommunityRulesException(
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
      request
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode(body);
    }
    final response = await _send(request);
    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw const CommunityRulesException(
            'The server returned invalid community rules data.',
          );
        }
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw CommunityRulesException(
        _errorMessage(decoded, response.statusCode),
        statusCode: response.statusCode,
      );
    }
    return decoded;
  }

  Future<http.Response> _send(http.BaseRequest request) async {
    try {
      return await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 30)),
      );
    } on TimeoutException {
      throw const CommunityRulesException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const CommunityRulesException(
        'Could not connect to the server. Check your connection.',
      );
    }
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const CommunityRulesException(
          'Your session has expired. Please sign in again.',
          statusCode: 401,
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const CommunityRulesException(
          'Community rules and violations are available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw CommunityRulesException(error.message);
    }
  }

  List<T> _parseList<T>(
    Object? response,
    T Function(Object?) parse,
    String label,
  ) {
    if (response is! List) {
      throw CommunityRulesException(
        'The server returned invalid $label data.',
      );
    }
    try {
      return response.map(parse).toList(growable: false);
    } on FormatException catch (error) {
      throw CommunityRulesException(
        'Invalid $label response: ${error.message}',
      );
    }
  }

  Map<String, String> _headers(String accessToken) => {
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      };

  Object? _decodeError(String body) {
    if (body.isEmpty) return null;
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }

  Object? _decodeJson(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      throw const CommunityRulesException(
        'The server returned invalid upload data.',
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
    if (value is String && value.isNotEmpty) return value;
    throw FormatException('Invalid "$key" in $context.');
  }

  String _fileNameFromHeaders(String? disposition, String documentUrl) {
    final match = RegExp(
      'filename="?([^";]+)"?',
      caseSensitive: false,
    ).firstMatch(disposition ?? '');
    final value = match?.group(1)?.replaceAll('"', '').trim();
    if (value != null && value.isNotEmpty) {
      return Uri.decodeComponent(value.split('/').last);
    }
    final pathSegments = Uri.tryParse(documentUrl)?.pathSegments;
    if (pathSegments != null && pathSegments.isNotEmpty) {
      return pathSegments.last;
    }
    return 'rule-document';
  }

  String _mimeType(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    return switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      'heic' => 'image/heic',
      'heif' => 'image/heif',
      'pdf' => 'application/pdf',
      _ => 'application/octet-stream',
    };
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
    return 'Could not complete the request ($statusCode).';
  }
}
