import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';

class SocietyAdminApiException implements Exception {
  const SocietyAdminApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class SocietyAdminApi {
  SocietyAdminApi({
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

  Future<Object?> get(String path) => _send('GET', path);

  Future<Object?> post(String path, Map<String, Object?> body) =>
      _send('POST', path, body: body);

  Future<Object?> patch(String path, Map<String, Object?> body) =>
      _send('PATCH', path, body: body);

  Future<Object?> put(String path, Map<String, Object?> body) =>
      _send('PUT', path, body: body);

  Future<Object?> delete(String path) => _send('DELETE', path);

  Future<http.Response> getFile(
    String path, {
    String accept = 'application/json',
  }) async {
    final response = await _sendAuthenticated('GET', path, accept: accept);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }

    Object? decoded;
    try {
      decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      decoded = null;
    }
    throw SocietyAdminApiException(
      _errorMessage(decoded, response.statusCode),
      statusCode: response.statusCode,
    );
  }

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async {
    final response = await _sendAuthenticated(method, path, body: body);
    final Object? decoded;
    try {
      decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      throw SocietyAdminApiException(
        response.statusCode >= 200 && response.statusCode < 300
            ? 'The server returned an invalid response.'
            : 'Request failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw SocietyAdminApiException(
        _errorMessage(decoded, response.statusCode),
        statusCode: response.statusCode,
      );
    }
    return decoded;
  }

  Future<http.Response> _sendAuthenticated(
    String method,
    String path, {
    Map<String, Object?>? body,
    String accept = 'application/json',
  }) async {
    final session = await _readSocietyAdminSession();
    final request = http.Request(
      method,
      ApiConfig.endpoint(path, baseUrl: _baseUrl),
    )
      ..headers['Accept'] = accept
      ..headers['Authorization'] = 'Bearer ${session.accessToken}';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    late final http.Response response;
    try {
      final streamedResponse =
          await _client.send(request).timeout(const Duration(seconds: 20));
      response = await http.Response.fromStream(streamedResponse)
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const SocietyAdminApiException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const SocietyAdminApiException(
        'Could not connect to the society admin service.',
      );
    }
    return response;
  }

  Future<AuthSession> _readSocietyAdminSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const SocietyAdminApiException(
          'Your session has expired. Please sign in again.',
        );
      }
      final isAdminAccess = session.profile.role == 'MODERATOR' &&
          session.profile.hasAdminAccess == true;
      if (session.profile.role != 'SOCIETY_ADMIN' && !isAdminAccess) {
        throw const SocietyAdminApiException(
          'These modules are only available to Society Admin or Admin App Access accounts.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw SocietyAdminApiException(error.message);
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
    return 'Request failed ($statusCode).';
  }
}
