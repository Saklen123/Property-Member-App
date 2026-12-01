import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'community_forms_models.dart';

class CommunityFormsException implements Exception {
  const CommunityFormsException(this.message);

  final String message;

  @override
  String toString() => message;
}

class CommunityFormUploadFile {
  const CommunityFormUploadFile({
    required this.name,
    required this.length,
    required this.openRead,
  });

  factory CommunityFormUploadFile.fromPlatformFile(PlatformFile file) =>
      CommunityFormUploadFile(
        name: file.name,
        length: () => file.length(),
        openRead: () => file.xFile.openRead(),
      );

  final String name;
  final Future<int?> Function() length;
  final Stream<List<int>> Function() openRead;
}

class CommunityFormsRepository {
  CommunityFormsRepository({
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

  Future<ResidentCommunityFormsResult> loadMyForms() async {
    final response = await _request(
      'GET',
      'community-forms/resident/my-forms',
    );
    try {
      return ResidentCommunityFormsResult.fromJson(response);
    } on FormatException catch (error) {
      throw CommunityFormsException(
        'Invalid resident community forms response: ${error.message}',
      );
    }
  }

  Future<void> submitForm({
    required String formId,
    required List<Map<String, Object>> answers,
  }) async {
    await _request(
      'POST',
      'community-forms/${Uri.encodeComponent(formId)}/submit',
      body: {'answers': answers},
    );
  }

  Future<String> uploadAnswerFile(CommunityFormUploadFile file) async {
    final session = await _readResidentSession();
    final mimeType = _mimeType(file.name);
    int? size;
    try {
      size = await file.length();
    } on FileSystemException {
      throw const CommunityFormsException(
        'Could not read the selected file. Please choose it again.',
      );
    }
    if (size == null) {
      throw const CommunityFormsException(
        'The selected file could not be opened. Please choose it again.',
      );
    }

    try {
      final signUri =
          ApiConfig.endpoint('uploads/sign', baseUrl: _baseUrl).replace(
        queryParameters: {
          'folder': 'haventria/community-forms/answers',
        },
      );
      final signatureResponse = await _send(
        http.Request('POST', signUri)
          ..headers.addAll(_headers(session.accessToken)),
      );
      if (signatureResponse.statusCode < 200 ||
          signatureResponse.statusCode >= 300) {
        throw CommunityFormsException(
          _errorMessage(
            _decodeError(signatureResponse.body),
            signatureResponse.statusCode,
          ),
        );
      }
      final signature = _requireObject(
          _decodeJson(signatureResponse.body), 'upload signature');
      final cloudName =
          _requireString(signature, 'cloudName', 'upload signature');
      final apiKey = _requireString(signature, 'apiKey', 'upload signature');
      final timestamp = signature['timestamp'];
      if (timestamp is! num) {
        throw const CommunityFormsException(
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
        throw CommunityFormsException(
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
        throw const CommunityFormsException(
          'The upload service returned an invalid file URL.',
        );
      }
      return url;
    } on FileSystemException {
      throw const CommunityFormsException(
        'Could not read the selected file. Please choose it again.',
      );
    } on FormatException catch (error) {
      throw CommunityFormsException(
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
          throw const CommunityFormsException(
            'The server returned invalid community forms data.',
          );
        }
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw CommunityFormsException(
        _errorMessage(decoded, response.statusCode),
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
      throw const CommunityFormsException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const CommunityFormsException(
        'Could not connect to the server. Check your connection.',
      );
    }
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const CommunityFormsException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const CommunityFormsException(
          'Community forms are available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw CommunityFormsException(error.message);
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
      throw const CommunityFormsException(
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
      'txt' => 'text/plain',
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
