import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import 'auth_models.dart';
import 'auth_session_store.dart';

class AuthRepository {
  AuthRepository({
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

  Future<LoginChallenge> login({
    required String email,
    required String password,
  }) async {
    final json = await _post('auth/login', {
      'email': email.trim().toLowerCase(),
      'password': password,
    });

    try {
      return LoginChallenge.fromJson(json);
    } on FormatException {
      throw const AuthException(
          'The server returned an invalid login response.');
    }
  }

  Future<AuthSession> selectProfile({
    required LoginChallenge challenge,
    required AuthProfile profile,
  }) async {
    if (!profile.isSelectable) {
      throw const AuthException('This profile is not available in this app.');
    }

    final json = await _post('auth/select-profile', {
      'preSessionToken': challenge.preSessionToken,
      'profileKey': profile.key,
    });

    late final AuthSession session;
    try {
      session = AuthSession.fromJson(json);
    } on FormatException {
      throw const AuthException('The server returned an invalid session.');
    }

    if (session.profile.key != profile.key || !session.profile.isSelectable) {
      throw const AuthException('The server returned a different profile.');
    }

    await _sessionStore.save(session);
    return session;
  }

  Future<void> clearSession() => _sessionStore.clear();

  void close() {
    if (_ownsClient) _client.close();
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, Object?> body,
  ) async {
    final endpoint = ApiConfig.endpoint(path, baseUrl: _baseUrl);

    late final http.Response response;
    try {
      response = await _client
          .post(
            endpoint,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const AuthException(
          'The request timed out. Check your connection.');
    } on http.ClientException {
      throw const AuthException('Could not connect to the sign-in service.');
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw AuthException(
        response.statusCode >= 200 && response.statusCode < 300
            ? 'The server returned an invalid response.'
            : 'Sign-in failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthException(
        _errorMessage(decoded, response.statusCode),
        statusCode: response.statusCode,
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw AuthException(
        'The server returned an invalid response.',
        statusCode: response.statusCode,
      );
    }
    return decoded;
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
    return 'Sign-in failed ($statusCode).';
  }
}
