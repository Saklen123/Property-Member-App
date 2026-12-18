import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import 'auth_models.dart';
import 'auth_session_store.dart';

class AdminAccessException implements Exception {
  const AdminAccessException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AdminAccessRepository {
  AdminAccessRepository({
    AuthSessionStore? sessionStore,
    http.Client? client,
    Uri? baseUrl,
  })  : _sessionStore = sessionStore ?? SecureAuthSessionStore(),
        _client = client ?? http.Client(),
        _ownsClient = client == null,
        _baseUrl = baseUrl ?? Uri.parse(ApiConfig.baseUrl);

  final AuthSessionStore _sessionStore;
  final http.Client _client;
  final bool _ownsClient;
  final Uri _baseUrl;

  Future<Set<String>> loadAssignedModules() async {
    final session = await _readSession();
    final headers = <String, String>{
      'Accept': 'application/json',
      'Authorization': 'Bearer ${session.accessToken}',
    };
    final societyId = session.profile.societyId;
    if (societyId?.isNotEmpty == true) {
      headers['X-Society-Id'] = societyId!;
    }

    late final http.Response response;
    try {
      response = await _client
          .get(ApiConfig.endpoint('auth/me', baseUrl: _baseUrl), headers: headers)
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const AdminAccessException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const AdminAccessException(
        'Could not connect to the admin service. Please try again.',
      );
    }

    Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw AdminAccessException(
        response.statusCode >= 200 && response.statusCode < 300
            ? 'The server returned an invalid access profile.'
            : 'Could not verify your Admin App access (${response.statusCode}).',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AdminAccessException(_errorMessage(decoded, response.statusCode));
    }
    if (decoded is! Map<String, dynamic> ||
        decoded['role'] != 'MODERATOR' ||
        decoded['hasAdminAccess'] != true ||
        decoded['assignedModules'] is! List) {
      throw const AdminAccessException(
        'Admin App access is not available for this account.',
      );
    }

    final modules = decoded['assignedModules'] as List;
    if (modules.any((module) => module is! String)) {
      throw const AdminAccessException(
        'The server returned an invalid module access list.',
      );
    }
    return modules.cast<String>().toSet();
  }

  void close() {
    if (_ownsClient) _client.close();
  }

  Future<AuthSession> _readSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const AdminAccessException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.role != 'MODERATOR' ||
          session.profile.hasAdminAccess != true) {
        throw const AdminAccessException(
          'Admin App access is not available for this account.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw AdminAccessException(error.message);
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
    return 'Could not verify your Admin App access ($statusCode).';
  }
}
