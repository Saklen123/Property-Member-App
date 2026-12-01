import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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
