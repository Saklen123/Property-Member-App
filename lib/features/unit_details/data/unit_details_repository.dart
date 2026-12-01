import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'unit_details_models.dart';

class ResidentUnitDocumentFile {
  const ResidentUnitDocumentFile({
    required this.bytes,
    required this.contentType,
    required this.fileName,
  });

  final Uint8List bytes;
  final String contentType;
  final String fileName;
}

class UnitDetailsException implements Exception {
  const UnitDetailsException(this.message);

  final String message;

  @override
  String toString() => message;
}

class UnitDetailsRepository {
  UnitDetailsRepository({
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

  Future<ResidentUnitDetails> loadMyUnitDetails() async {
    final session = await _readResidentSession();
    final response = await _sendRequest(
      http.Request(
        'GET',
        ApiConfig.endpoint('me/unit-details', baseUrl: _baseUrl),
      )..headers.addAll(_headers(session.accessToken)),
    );
    try {
      return ResidentUnitDetails.fromJson(response);
    } on FormatException catch (error) {
      throw UnitDetailsException(
        'Invalid unit details response: ${error.message}',
      );
    }
  }

  Future<ResidentUnitDocumentFile> downloadDocument(
    ResidentUnitDocument document,
  ) async {
    final session = await _readResidentSession();
    final uri = ApiConfig.endpoint(
      'admin-files/resident/download/${Uri.encodeComponent(document.id)}',
      baseUrl: _baseUrl,
    );
    final request = http.Request(
      'GET',
      uri.replace(queryParameters: {'inline': 'false'}),
    )..headers.addAll({
        ..._headers(session.accessToken),
        'Accept': '*/*',
      });

    final response = await _sendRawRequest(request);
    final filename = response.headers['content-disposition']
            ?.split('filename=')
            .last
            .replaceAll('"', '')
            .trim() ??
        document.fileName;
    return ResidentUnitDocumentFile(
      bytes: response.bodyBytes,
      contentType:
          response.headers['content-type'] ?? 'application/octet-stream',
      fileName: filename.isEmpty ? document.fileName : filename,
    );
  }

  Future<Object?> _sendRequest(http.Request request) async {
    final response = await _sendRawRequest(request);
    if (response.body.isEmpty) return null;
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw const UnitDetailsException(
        'The server returned an invalid unit details response.',
      );
    }
  }

  Future<http.Response> _sendRawRequest(http.Request request) async {
    late final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 45)),
      );
    } on TimeoutException {
      throw const UnitDetailsException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const UnitDetailsException(
        'Could not connect. Check your connection and try again.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      Object? decoded;
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        decoded = null;
      }
      throw UnitDetailsException(_errorMessage(decoded, response.statusCode));
    }
    return response;
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const UnitDetailsException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const UnitDetailsException(
          'Unit Details are available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw UnitDetailsException(error.message);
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
    return 'Could not load unit details ($statusCode).';
  }
}
