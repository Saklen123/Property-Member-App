import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'parking_models.dart';

class ResidentParkingException implements Exception {
  const ResidentParkingException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ResidentParkingRepository {
  ResidentParkingRepository({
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

  Future<ResidentParkingData> loadMyParking() async {
    final session = await _readResidentSession();
    final request = http.Request(
      'GET',
      ApiConfig.endpoint('me/parking', baseUrl: _baseUrl),
    )..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer ${session.accessToken}',
      });

    late final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 30)),
      );
    } on TimeoutException {
      throw const ResidentParkingException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const ResidentParkingException(
        'Could not load parking details. Check your connection.',
      );
    }

    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw const ResidentParkingException(
            'The server returned invalid parking data.',
          );
        }
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ResidentParkingException(
        _errorMessage(decoded, response.statusCode),
      );
    }
    try {
      return ResidentParkingData.fromJson(decoded);
    } on FormatException catch (error) {
      throw ResidentParkingException(
        'Invalid parking response: ${error.message}',
      );
    }
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const ResidentParkingException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const ResidentParkingException(
          'Parking details are available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw ResidentParkingException(error.message);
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
    return 'Could not load parking details ($statusCode).';
  }
}
