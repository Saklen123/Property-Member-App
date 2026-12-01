import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'amenity_event_models.dart';

class ResidentAmenityEventException implements Exception {
  const ResidentAmenityEventException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ResidentAmenityEventRepository {
  ResidentAmenityEventRepository({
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

  Future<List<ResidentAmenity>> loadAmenities() async {
    final response = await _request('GET', 'amenity/amenities');
    return _parseList(response, ResidentAmenity.fromJson, 'amenities');
  }

  Future<List<ResidentAmenitySlot>> loadSlots({
    required String amenityId,
    required DateTime date,
  }) async {
    final query = Uri(
      queryParameters: {
        'amenityId': amenityId,
        'date': _dateOnly(date),
      },
    ).query;
    final response = await _request('GET', 'amenity/slots?$query');
    return _parseList(response, ResidentAmenitySlot.fromJson, 'slots');
  }

  Future<List<ResidentAmenityBooking>> loadMyBookings() async {
    final session = await _readResidentSession();
    final unitId = session.profile.unitId;
    if (unitId == null || unitId.isEmpty) {
      throw const ResidentAmenityEventException(
        'Your resident profile is not linked to a unit.',
      );
    }
    final query = Uri(queryParameters: {'unitId': unitId}).query;
    final response = await _request('GET', 'amenity/bookings?$query');
    return _parseList(response, ResidentAmenityBooking.fromJson, 'bookings');
  }

  Future<List<ResidentCommunityEvent>> loadPublishedEvents() async {
    final query = Uri(queryParameters: {'status': 'PUBLISHED'}).query;
    final response = await _request('GET', 'events?$query');
    return _parseList(response, ResidentCommunityEvent.fromJson, 'events');
  }

  Future<List<ResidentEventInvitation>> loadMyEventInvitations() async {
    final response = await _request('GET', 'events/mine');
    return _parseList(
      response,
      ResidentEventInvitation.fromJson,
      'event invitations',
    );
  }

  Future<ResidentAmenityBooking> createBooking({
    required String amenityId,
    required DateTime startsAt,
    required DateTime endsAt,
    required int persons,
  }) async {
    final session = await _readResidentSession();
    final unitId = session.profile.unitId;
    if (unitId == null || unitId.isEmpty) {
      throw const ResidentAmenityEventException(
        'Your resident profile is not linked to a unit.',
      );
    }
    final response = await _request(
      'POST',
      'amenity/bookings',
      body: {
        'amenityId': amenityId,
        'unitId': unitId,
        'startsAt': startsAt.toUtc().toIso8601String(),
        'endsAt': endsAt.toUtc().toIso8601String(),
        'persons': persons,
      },
    );
    try {
      return ResidentAmenityBooking.fromJson(response);
    } on FormatException catch (error) {
      throw ResidentAmenityEventException(
        'Invalid booking response: ${error.message}',
      );
    }
  }

  Future<void> cancelBooking(String bookingId, {String? reason}) async {
    await _request(
      'POST',
      'amenity/bookings/${Uri.encodeComponent(bookingId)}/cancel',
      body: {'reason': reason},
    );
  }

  Future<ResidentEventRsvp> respondToEvent({
    required String eventId,
    required String response,
    required int guests,
  }) async {
    final result = await _request(
      'POST',
      'events/${Uri.encodeComponent(eventId)}/rsvp',
      body: {'response': response, 'guests': guests},
    );
    try {
      return ResidentEventRsvp.fromJson(result);
    } on FormatException catch (error) {
      throw ResidentAmenityEventException(
        'Invalid RSVP response: ${error.message}',
      );
    }
  }

  Future<Object?> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async {
    final session = await _readResidentSession();
    final headers = <String, String>{
      'Accept': 'application/json',
      'Authorization': 'Bearer ${session.accessToken}',
    };
    if (body != null) headers['Content-Type'] = 'application/json';
    final request =
        http.Request(method, ApiConfig.endpoint(path, baseUrl: _baseUrl))
          ..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);

    late final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 30)),
      );
    } on TimeoutException {
      throw const ResidentAmenityEventException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const ResidentAmenityEventException(
        'Could not connect to the server. Check your connection.',
      );
    }

    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw const ResidentAmenityEventException(
            'The server returned invalid amenity and event data.',
          );
        }
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ResidentAmenityEventException(
        _errorMessage(decoded, response.statusCode),
      );
    }
    return decoded;
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const ResidentAmenityEventException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const ResidentAmenityEventException(
          'Amenity bookings and events are available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw ResidentAmenityEventException(error.message);
    }
  }

  List<T> _parseList<T>(
    Object? response,
    T Function(Object?) parse,
    String label,
  ) {
    if (response is! List) {
      throw ResidentAmenityEventException(
        'The server returned invalid $label data.',
      );
    }
    try {
      return response.map(parse).toList(growable: false);
    } on FormatException catch (error) {
      throw ResidentAmenityEventException(
        'Invalid $label response: ${error.message}',
      );
    }
  }

  String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  String _errorMessage(Object? response, int statusCode) {
    if (response is Map<String, dynamic>) {
      final message = response['message'];
      if (message is String && message.isNotEmpty) return message;
      if (message is List) {
        final messages = message.whereType<String>().toList();
        if (messages.isNotEmpty) return messages.join(', ');
      }
    }
    return 'Could not complete the request ($statusCode).';
  }
}
