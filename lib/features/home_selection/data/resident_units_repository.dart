import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'resident_units_models.dart';

class ResidentUnitsException implements Exception {
  const ResidentUnitsException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ResidentUnitsRepository {
  ResidentUnitsRepository({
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

  Future<ResidentUnitsSnapshot> loadMyUnits() async {
    final session = await _readResidentSession();
    final request = http.Request(
      'GET',
      ApiConfig.endpoint('me/units', baseUrl: _baseUrl),
    )..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer ${session.accessToken}',
      });
    final response = await _send(request, action: 'load your units');
    final decoded = _decodeResponse(response, action: 'units');
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ResidentUnitsException(
        _errorMessage(decoded, response.statusCode, action: 'load your units'),
      );
    }
    if (decoded is! List) {
      throw const ResidentUnitsException(
        'The server returned invalid assigned-unit data.',
      );
    }

    final units = <ResidentUnit>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        units.add(ResidentUnit.fromJson(decoded[index]));
      } on FormatException catch (error) {
        throw ResidentUnitsException(
          'Invalid assigned-unit response at item ${index + 1}: ${error.message}',
        );
      }
    }
    return ResidentUnitsSnapshot(
      units: List.unmodifiable(units),
      activeUnitId: session.profile.unitId,
    );
  }

  Future<AuthSession> switchUnit(String unitId) async {
    final session = await _readResidentSession();
    final request = http.Request(
      'POST',
      ApiConfig.endpoint('me/switch-unit', baseUrl: _baseUrl),
    )
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer ${session.accessToken}',
        'Content-Type': 'application/json',
      })
      ..body = jsonEncode({'unitId': unitId});

    final response = await _send(request, action: 'switch units');
    final decoded = _decodeResponse(response, action: 'session');
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ResidentUnitsException(
        _errorMessage(decoded, response.statusCode, action: 'switch units'),
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const ResidentUnitsException(
        'The server returned an invalid unit-switch session.',
      );
    }

    late final AuthSession switchedSession;
    try {
      switchedSession = AuthSession.fromJson(decoded);
    } on FormatException {
      throw const ResidentUnitsException(
        'The server returned an incomplete unit-switch session.',
      );
    }
    if (switchedSession.profile.family != AuthRoleFamily.resident ||
        switchedSession.profile.unitId != unitId) {
      throw const ResidentUnitsException(
        'The server returned a session for a different unit.',
      );
    }

    try {
      await _sessionStore.save(switchedSession);
    } on AuthException catch (error) {
      throw ResidentUnitsException(error.message);
    }
    return switchedSession;
  }

  Future<http.Response> _send(
    http.BaseRequest request, {
    required String action,
  }) async {
    try {
      return await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 30)),
      );
    } on TimeoutException {
      throw ResidentUnitsException(
        'The request to $action timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw ResidentUnitsException(
        'Could not connect to $action. Check your connection.',
      );
    }
  }

  Object? _decodeResponse(http.Response response, {required String action}) {
    try {
      return jsonDecode(response.body);
    } on FormatException {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        throw ResidentUnitsException(
          'The server returned invalid $action data.',
        );
      }
      return null;
    }
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const ResidentUnitsException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const ResidentUnitsException(
          'Unit switching is available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw ResidentUnitsException(error.message);
    }
  }

  String _errorMessage(
    Object? response,
    int statusCode, {
    required String action,
  }) {
    if (response is Map<String, dynamic>) {
      final message = response['message'];
      if (message is String && message.isNotEmpty) return message;
      if (message is List) {
        final messages = message.whereType<String>().toList();
        if (messages.isNotEmpty) return messages.join(', ');
      }
    }
    return 'Could not $action ($statusCode).';
  }
}
