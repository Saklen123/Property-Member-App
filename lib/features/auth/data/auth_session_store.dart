import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import 'auth_models.dart';

abstract interface class AuthSessionStore {
  Future<void> save(AuthSession session);
  Future<AuthSession?> read();
  Future<void> clear();
}

class SecureAuthSessionStore implements AuthSessionStore {
  SecureAuthSessionStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _sessionKey = 'jp_member_auth_session';
  final FlutterSecureStorage _storage;

  @override
  Future<void> save(AuthSession session) async {
    try {
      await _storage.write(
        key: _sessionKey,
        value: jsonEncode(session.toJson()),
      );
    } on PlatformException {
      throw const AuthException('Could not securely save your sign-in.');
    }
  }

  @override
  Future<AuthSession?> read() async {
    final session = await _readStoredSession();
    if (session == null) return null;
    return AuthSessionRefresher(sessionStore: this).refreshIfNeeded(session);
  }

  Future<AuthSession?> _readStoredSession() async {
    try {
      final value = await _storage.read(key: _sessionKey);
      if (value == null) return null;
      final decoded = jsonDecode(value);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Saved session must be an object.');
      }
      return AuthSession.fromJson(decoded);
    } on PlatformException {
      throw const AuthException('Could not read your saved sign-in.');
    } on FormatException {
      try {
        await _storage.delete(key: _sessionKey);
      } on PlatformException {
        throw const AuthException(
          'Saved sign-in data is invalid and could not be cleared.',
        );
      }
      throw const AuthException(
          'Saved sign-in data is invalid. Sign in again.');
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _sessionKey);
    } on PlatformException {
      throw const AuthException('Could not securely clear your sign-in.');
    }
  }
}

class AuthSessionRefresher {
  AuthSessionRefresher({
    required AuthSessionStore sessionStore,
    http.Client? client,
    Uri? baseUrl,
    DateTime Function()? clock,
  })  : _sessionStore = sessionStore,
        _client = client,
        _baseUrl = baseUrl ?? Uri.parse(ApiConfig.baseUrl),
        _clock = clock ?? DateTime.now;

  static const _refreshWindow = Duration(minutes: 2);
  static Future<AuthSession>? _inFlightRefresh;
  static String? _inFlightRefreshToken;

  final AuthSessionStore _sessionStore;
  final http.Client? _client;
  final Uri _baseUrl;
  final DateTime Function() _clock;

  Future<AuthSession> refreshIfNeeded(AuthSession session) {
    final expiresAt = _accessTokenExpiry(session.accessToken);
    if (expiresAt == null ||
        expiresAt.isAfter(_clock().toUtc().add(_refreshWindow))) {
      return Future.value(session);
    }

    final pendingRefresh = _inFlightRefresh;
    if (pendingRefresh != null &&
        _inFlightRefreshToken == session.refreshToken) {
      return pendingRefresh;
    }

    late final Future<AuthSession> refresh;
    refresh = _refresh(session).whenComplete(() {
      if (identical(_inFlightRefresh, refresh)) {
        _inFlightRefresh = null;
        _inFlightRefreshToken = null;
      }
    });
    _inFlightRefresh = refresh;
    _inFlightRefreshToken = session.refreshToken;
    return refresh;
  }

  Future<AuthSession> _refresh(AuthSession session) async {
    final client = _client ?? http.Client();
    late final http.Response response;
    try {
      response = await client
          .post(
            ApiConfig.endpoint('auth/refresh', baseUrl: _baseUrl),
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'refreshToken': session.refreshToken}),
          )
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const AuthException(
        'Refreshing your sign-in timed out. Please try again.',
      );
    } on http.ClientException {
      throw const AuthException(
        'Could not refresh your sign-in. Check your connection and try again.',
      );
    } finally {
      if (_client == null) client.close();
    }

    Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        throw const AuthException(
          'The server returned an invalid refreshed session.',
        );
      }
      decoded = null;
    }

    if (response.statusCode == 401) {
      await _sessionStore.clear();
      throw const AuthException(
        'Your sign-in has expired. Please log in again.',
        statusCode: 401,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthException(
        _refreshErrorMessage(decoded, response.statusCode),
        statusCode: response.statusCode,
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const AuthException(
        'The server returned an invalid refreshed session.',
      );
    }

    late final AuthSession refreshedSession;
    try {
      refreshedSession = AuthSession.fromJson(decoded);
    } on FormatException {
      throw const AuthException(
        'The server returned an invalid refreshed session.',
      );
    }
    if (refreshedSession.profile.key != session.profile.key) {
      throw const AuthException(
        'The server returned a different profile while refreshing your sign-in.',
      );
    }

    await _sessionStore.save(refreshedSession);
    return refreshedSession;
  }

  DateTime? _accessTokenExpiry(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;

    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (payload is! Map<String, dynamic>) return null;
      final expiration = payload['exp'];
      if (expiration is! num || !expiration.isFinite || expiration <= 0) {
        return null;
      }
      return DateTime.fromMillisecondsSinceEpoch(
        (expiration * 1000).round(),
        isUtc: true,
      );
    } on FormatException {
      return null;
    } on RangeError {
      return null;
    }
  }

  String _refreshErrorMessage(Object? response, int statusCode) {
    if (response is Map<String, dynamic>) {
      final message = response['message'];
      if (message is String && message.isNotEmpty) return message;
      if (message is List) {
        final messages = message.whereType<String>().toList();
        if (messages.isNotEmpty) return messages.join(', ');
      }
    }
    return 'Could not refresh your sign-in ($statusCode).';
  }
}
