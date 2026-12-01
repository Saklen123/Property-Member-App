import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'file_manager_models.dart';

class FileManagerException implements Exception {
  const FileManagerException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ResidentFileUpload {
  const ResidentFileUpload({
    required this.name,
    required this.length,
    required this.openRead,
  });

  factory ResidentFileUpload.fromPlatformFile(PlatformFile file) =>
      ResidentFileUpload(
        name: file.name,
        length: () => file.length(),
        openRead: () => file.xFile.openRead(),
      );

  final String name;
  final Future<int?> Function() length;
  final Stream<List<int>> Function() openRead;
}

class FileManagerRepository {
  FileManagerRepository({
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

  Future<List<ResidentManagedFile>> loadMyUnitFiles() async {
    final response = await _request(
      'GET',
      'admin-files/resident/my-unit-files',
    );
    return _parseList(response, 'My Unit files');
  }

  Future<List<ResidentManagedFile>> loadSocietyFiles() async {
    final response = await _request(
      'GET',
      'admin-files/resident/society-files',
    );
    return _parseList(response, 'Society documents');
  }

  Future<ResidentFileActivityResult> loadActivityLogs() async {
    final response = await _request(
      'GET',
      'admin-files/resident/my-unit-logs?page=1&limit=100',
    );
    try {
      return ResidentFileActivityResult.fromJson(response);
    } on FormatException catch (error) {
      throw FileManagerException(
        'Invalid file activity response: ${error.message}',
      );
    }
  }

  Future<void> uploadUnitFile({
    required String fileName,
    required String fileUrl,
    required String filePublicId,
    String? description,
  }) async {
    await _request(
      'POST',
      'admin-files/resident/my-unit-files',
      body: {
        'fileName': fileName,
        'fileUrl': fileUrl,
        'filePublicId': filePublicId,
        if (description != null) 'description': description,
      },
    );
  }

  Future<void> updateUnitFile({
    required String id,
    String? fileName,
    String? description,
    String? fileUrl,
    String? filePublicId,
  }) async {
    await _request(
      'PATCH',
      'admin-files/resident/files/${Uri.encodeComponent(id)}',
      body: {
        if (fileName != null) 'fileName': fileName,
        if (description != null) 'description': description,
        if (fileUrl != null) 'fileUrl': fileUrl,
        if (filePublicId != null) 'filePublicId': filePublicId,
      },
    );
  }

  Future<ResidentManagedFileDownload> downloadFile({
    required ResidentManagedFile file,
    bool inline = false,
  }) async {
    final session = await _readResidentSession();
    final uri = ApiConfig.endpoint(
      'admin-files/resident/download/${Uri.encodeComponent(file.id)}',
      baseUrl: _baseUrl,
    ).replace(queryParameters: {'inline': inline.toString()});
    final request = http.Request('GET', uri)
      ..headers.addAll({
        ..._headers(session.accessToken),
        'Accept': '*/*',
      });
    final response = await _send(request);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw FileManagerException(
        _errorMessage(_decodeError(response.body), response.statusCode),
      );
    }
    return ResidentManagedFileDownload(
      bytes: response.bodyBytes,
      fileName: _fileNameFromHeaders(
        response.headers['content-disposition'],
        file.fileName,
      ),
      contentType:
          response.headers['content-type'] ?? 'application/octet-stream',
    );
  }

  Future<(String, String)> uploadFile(ResidentFileUpload file) async {
    final session = await _readResidentSession();
    final mimeType = _mimeType(file.name);
    int? size;
    try {
      size = await file.length();
    } on FileSystemException {
      throw const FileManagerException(
        'Could not read the selected file. Please choose it again.',
      );
    }
    if (size == null) {
      throw const FileManagerException(
        'The selected file could not be opened. Please choose it again.',
      );
    }

    try {
      final signUri =
          ApiConfig.endpoint('uploads/sign', baseUrl: _baseUrl).replace(
        queryParameters: {'folder': 'haventria/admin-files/documents'},
      );
      final signatureResponse = await _send(
        http.Request('POST', signUri)
          ..headers.addAll(_headers(session.accessToken)),
      );
      if (signatureResponse.statusCode < 200 ||
          signatureResponse.statusCode >= 300) {
        throw FileManagerException(
          _errorMessage(
            _decodeError(signatureResponse.body),
            signatureResponse.statusCode,
          ),
        );
      }

      final signature = _requireObject(
        _decodeJson(signatureResponse.body),
        'upload signature',
      );
      final cloudName =
          _requireString(signature, 'cloudName', 'upload signature');
      final apiKey = _requireString(signature, 'apiKey', 'upload signature');
      final timestamp = signature['timestamp'];
      if (timestamp is! num) {
        throw const FileManagerException(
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
      if (uploadResponse.statusCode < 200 ||
          uploadResponse.statusCode >= 300) {
        throw FileManagerException(
          _errorMessage(
            _decodeError(uploadResponse.body),
            uploadResponse.statusCode,
          ),
        );
      }
      final result =
          _requireObject(_decodeJson(uploadResponse.body), 'upload response');
      final url = _requireString(result, 'secure_url', 'upload response');
      final publicId = _requireString(result, 'public_id', 'upload response');
      if (Uri.tryParse(url)?.scheme != 'https') {
        throw const FileManagerException(
          'The upload service returned an invalid file URL.',
        );
      }
      return (url, publicId);
    } on FileSystemException {
      throw const FileManagerException(
        'Could not read the selected file. Please choose it again.',
      );
    } on FormatException catch (error) {
      throw FileManagerException(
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
          throw const FileManagerException(
            'The server returned invalid file manager data.',
          );
        }
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw FileManagerException(
        _errorMessage(decoded, response.statusCode),
      );
    }
    return decoded;
  }

  Future<http.Response> _send(http.BaseRequest request) async {
    try {
      return await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 45)),
      );
    } on TimeoutException {
      throw const FileManagerException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const FileManagerException(
        'Could not connect to the server. Check your connection.',
      );
    }
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const FileManagerException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const FileManagerException(
          'File Manager is available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw FileManagerException(error.message);
    }
  }

  Map<String, String> _headers(String accessToken) => {
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      };

  List<ResidentManagedFile> _parseList(Object? value, String context) {
    if (value is! List) {
      throw FileManagerException(
        'Invalid $context response: expected a list.',
      );
    }
    try {
      return value
          .map(ResidentManagedFile.fromJson)
          .toList(growable: false);
    } on FormatException catch (error) {
      throw FileManagerException('Invalid $context response: ${error.message}');
    }
  }

  Object? _decodeJson(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      throw const FileManagerException(
        'The server returned invalid upload data.',
      );
    }
  }

  Object? _decodeError(String body) {
    if (body.isEmpty) return null;
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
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
    throw FormatException('Invalid "$key" in $context.');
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
    return 'File Manager request failed ($statusCode).';
  }

  String _fileNameFromHeaders(String? disposition, String fallback) {
    if (disposition == null) return fallback;
    final match = RegExp(
      'filename="?([^";]+)"?',
      caseSensitive: false,
    ).firstMatch(disposition);
    final fileName = match?.group(1)?.trim();
    if (fileName == null || fileName.isEmpty) return fallback;
    return Uri.decodeComponent(fileName);
  }

  String _mimeType(String name) {
    switch (name.split('.').last.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'svg':
        return 'image/svg+xml';
      case 'pdf':
        return 'application/pdf';
      case 'txt':
        return 'text/plain';
      case 'csv':
        return 'text/csv';
      default:
        return 'application/octet-stream';
    }
  }
}
