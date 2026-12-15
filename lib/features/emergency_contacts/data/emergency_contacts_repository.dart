import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'emergency_contact_models.dart';

class EmergencyContactsException implements Exception {
  const EmergencyContactsException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ResidentEmergencyContactsRepository {
  ResidentEmergencyContactsRepository({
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

  Future<List<ResidentEmergencyContact>> loadContacts() async {
    final session = await _readResidentSession();
    final request = http.Request(
      'GET',
      ApiConfig.endpoint('emergency-contacts/resident', baseUrl: _baseUrl),
    )..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer ${session.accessToken}',
      });
    final response = await _send(request);

    Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        throw const EmergencyContactsException(
          'The server returned invalid emergency contacts data.',
        );
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw EmergencyContactsException(
        _errorMessage(decoded, response.statusCode),
      );
    }
    if (decoded is! List) {
      throw const EmergencyContactsException(
        'The server returned invalid emergency contacts data.',
      );
    }

    final contacts = <ResidentEmergencyContact>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        contacts.add(ResidentEmergencyContact.fromJson(decoded[index]));
      } on FormatException catch (error) {
        throw EmergencyContactsException(
          'Invalid emergency contact at item ${index + 1}: ${error.message}',
        );
      }
    }
    return contacts;
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const EmergencyContactsException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const EmergencyContactsException(
          'Emergency contacts are available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw EmergencyContactsException(error.message);
    }
  }

  Future<http.Response> _send(http.BaseRequest request) async {
    try {
      return await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 30)),
      );
    } on TimeoutException {
      throw const EmergencyContactsException(
        'The emergency contacts request timed out. Check your connection.',
      );
    } on http.ClientException {
      throw const EmergencyContactsException(
        'Could not connect to emergency contacts. Check your connection.',
      );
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
    return 'Could not load emergency contacts ($statusCode).';
  }
}
