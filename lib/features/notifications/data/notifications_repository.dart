import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'notification_item.dart';

class NotificationsRepository {
  NotificationsRepository({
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

  Future<List<NotificationItem>> loadNotifications() async {
    final response = await _request('GET', 'notifications');
    final Object? decoded = _decode(response);
    final Object? rawItems = decoded is List
        ? decoded
        : decoded is Map<String, dynamic>
            ? decoded['data'] ?? decoded['items'] ?? decoded['notifications']
            : null;
    if (rawItems is! List) {
      throw const NotificationsException(
        'The server returned an invalid notifications list.',
      );
    }

    try {
      return rawItems.map(NotificationItem.fromJson).toList(growable: false);
    } on FormatException catch (error) {
      throw NotificationsException(
        'The server returned an invalid notification: ${error.message}',
      );
    }
  }

  Future<void> markAsRead(String id) async {
    await _request('PATCH', 'notifications/${Uri.encodeComponent(id)}/read');
  }

  Future<void> markAllAsRead() async {
    await _request('PATCH', 'notifications/read-all');
  }

  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {
    await _request(
      'POST',
      'notifications/register-token',
      body: {'token': token, 'platform': platform},
    );
  }

  Future<void> unregisterDeviceToken(String token) async {
    await _request(
      'POST',
      'notifications/unregister-token',
      body: {'token': token},
    );
  }

  void close() {
    if (_ownsClient) _client.close();
  }

  Future<AuthSession?> _readSession() async {
    try {
      return await _sessionStore.read();
    } on AuthException catch (error) {
      throw NotificationsException(error.message, statusCode: error.statusCode);
    }
  }

  Future<http.Response> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async {
    final session = await _readSession();
    if (session == null) {
      throw const NotificationsException(
        'Your sign-in has expired. Please log in again.',
      );
    }

    final endpoint = ApiConfig.endpoint(path, baseUrl: _baseUrl);
    final headers = <String, String>{
      'Accept': 'application/json',
      'Authorization': 'Bearer ${session.accessToken}',
    };
    final societyId = session.profile.societyId;
    if (societyId != null && societyId.isNotEmpty) {
      headers['X-Society-Id'] = societyId;
    }
    final unitId = session.profile.unitId;
    if (unitId != null && unitId.isNotEmpty) {
      headers['X-Unit-Id'] = unitId;
    }
    if (body != null) headers['Content-Type'] = 'application/json';

    try {
      final Future<http.Response> request = switch (method) {
        'GET' => _client.get(endpoint, headers: headers),
        'PATCH' => _client.patch(
            endpoint,
            headers: headers,
            body: body == null ? null : jsonEncode(body),
          ),
        'POST' => _client.post(
            endpoint,
            headers: headers,
            body: body == null ? null : jsonEncode(body),
          ),
        _ => throw ArgumentError.value(method, 'method'),
      };
      final response = await request.timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw NotificationsException(
          _errorMessage(response),
          statusCode: response.statusCode,
        );
      }
      return response;
    } on TimeoutException {
      throw const NotificationsException(
        'The notification request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const NotificationsException(
        'Could not connect to notifications. Check your connection and try again.',
      );
    }
  }

  Object? _decode(http.Response response) {
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw const NotificationsException(
        'The server returned an invalid notifications response.',
      );
    }
  }

  String _errorMessage(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final message = decoded['message'];
        if (message is String && message.isNotEmpty) return message;
        if (message is List) {
          final messages = message.whereType<String>().toList();
          if (messages.isNotEmpty) return messages.join(', ');
        }
      }
    } on FormatException {
      return 'Notification request failed (${response.statusCode}).';
    }
    return 'Notification request failed (${response.statusCode}).';
  }
}

class NotificationsException implements Exception {
  const NotificationsException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
