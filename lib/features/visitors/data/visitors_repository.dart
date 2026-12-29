import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'visitors_models.dart';

class VisitorsException implements Exception {
  const VisitorsException(this.message);

  final String message;

  @override
  String toString() => message;
}

class VisitorsRepository {
  VisitorsRepository({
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

  Future<ResidentVisitorsData> loadVisitors() async {
    final session = await _readResidentSession();
    final responses = await Future.wait<Object?>([
      _request(
        session,
        'GET',
        'gatekeeper/resident/visitors/summary',
      ),
      _request(
        session,
        'GET',
        'gatekeeper/resident/visitors',
      ),
      _request(
        session,
        'GET',
        'gatekeeper/resident/visitors/pre-visitors',
      ),
    ]);

    try {
      return ResidentVisitorsData(
        summary: ResidentVisitorSummary.fromJson(responses[0]),
        logs: _parseList(
            responses[1], 'visitor logs', ResidentVisitorLog.fromJson),
        expectedVisitors: _parseList(
          responses[2],
          'expected visitors',
          ResidentExpectedVisitor.fromJson,
        ),
      );
    } on FormatException catch (error) {
      throw VisitorsException('Invalid Visitors response: ${error.message}');
    }
  }

  Future<ResidentExpectedVisitor> createPreVisitor({
    required String expectedName,
    required String phone,
    required String visitorType,
    required String? subPurpose,
    required String expectedDate,
    required String? expectedTime,
    required String? vehicleNumber,
    required String? notes,
    required String visitorCode,
    required int guestCount,
  }) async {
    final session = await _readResidentSession();
    final response = await _request(
      session,
      'POST',
      'gatekeeper/resident/visitors/pre-visitor',
      body: {
        'expectedName': expectedName,
        'phone': phone,
        'visitorType': visitorType,
        'subPurpose': subPurpose,
        'expectedDate': expectedDate,
        if (expectedTime != null) 'expectedTime': expectedTime,
        'vehicleNumber': _vehicleNumberForApi(vehicleNumber),
        if (notes != null) 'notes': notes,
        'visitorCode': visitorCode,
        'guestCount': guestCount,
      },
    );
    try {
      return ResidentExpectedVisitor.fromJson(response);
    } on FormatException catch (error) {
      throw VisitorsException(
          'Invalid created visitor response: ${error.message}');
    }
  }

  Future<ResidentExpectedVisitor> updatePreVisitor({
    required String id,
    required String expectedName,
    required String phone,
    required String visitorType,
    required String? subPurpose,
    required String expectedDate,
    required String? expectedTime,
    required String? vehicleNumber,
    required String? notes,
    required String visitorCode,
    required int guestCount,
  }) async {
    final session = await _readResidentSession();
    final response = await _request(
      session,
      'PATCH',
      'gatekeeper/resident/visitors/pre-visitor/${Uri.encodeComponent(id)}',
      body: {
        'expectedName': expectedName,
        'phone': phone,
        'visitorType': visitorType,
        'subPurpose': subPurpose,
        'expectedDate': expectedDate,
        'expectedTime': expectedTime,
        'vehicleNumber': _vehicleNumberForApi(vehicleNumber),
        'notes': notes,
        'visitorCode': visitorCode,
        'guestCount': guestCount,
      },
    );
    try {
      return ResidentExpectedVisitor.fromJson(response);
    } on FormatException catch (error) {
      throw VisitorsException(
          'Invalid updated visitor response: ${error.message}');
    }
  }

  String _vehicleNumberForApi(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? 'NA' : normalized;
  }

  Future<void> approveVisitorRequest(
    String logId, {
    String? unitId,
    String? societyId,
  }) =>
      _respondToVisitorRequest(
        logId,
        'approve',
        unitId: unitId,
        societyId: societyId,
      );

  Future<void> rejectVisitorRequest(
    String logId, {
    String? unitId,
    String? societyId,
  }) =>
      _respondToVisitorRequest(
        logId,
        'reject',
        unitId: unitId,
        societyId: societyId,
      );

  Future<void> _respondToVisitorRequest(
    String logId,
    String action, {
    String? unitId,
    String? societyId,
  }) async {
    final session = await _readResidentSession();
    await _request(
      session,
      'POST',
      'me/visitors/${Uri.encodeComponent(logId)}/$action',
      body: {
        if (unitId?.trim().isNotEmpty == true)
          'unitId': unitId!.trim()
        else if (session.profile.unitId?.isNotEmpty == true)
          'unitId': session.profile.unitId,
        if (societyId?.trim().isNotEmpty == true)
          'societyId': societyId!.trim()
        else if (session.profile.societyId?.isNotEmpty == true)
          'societyId': session.profile.societyId,
      },
    );
  }

  Future<Object?> _request(
    AuthSession session,
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async {
    final request = http.Request(
      method,
      ApiConfig.endpoint(path, baseUrl: _baseUrl),
    )..headers.addAll(_headers(session.accessToken));
    if (body != null) {
      request
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode(body);
    }
    final response = await _send(request);
    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw const VisitorsException(
            'The server returned invalid visitor data.',
          );
        }
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw VisitorsException(
        _errorMessage(decoded, response.statusCode),
      );
    }
    return decoded;
  }

  Future<http.Response> _send(http.BaseRequest request) async {
    try {
      return await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 45)),
      );
    } on TimeoutException {
      throw const VisitorsException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const VisitorsException(
        'Could not connect to the server. Check your connection.',
      );
    }
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const VisitorsException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const VisitorsException(
          'Visitors are available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw VisitorsException(error.message);
    }
  }

  Map<String, String> _headers(String accessToken) => {
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      };

  List<T> _parseList<T>(
    Object? value,
    String context,
    T Function(Object?) parse,
  ) {
    if (value is! List) {
      throw FormatException('Expected a list for $context.');
    }
    return value.map(parse).toList(growable: false);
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
    return 'Visitors request failed ($statusCode).';
  }
}
