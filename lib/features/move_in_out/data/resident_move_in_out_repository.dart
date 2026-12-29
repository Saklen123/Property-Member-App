import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'resident_move_in_out_models.dart';

class ResidentMoveInOutException implements Exception {
  const ResidentMoveInOutException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ResidentMoveInOutRepository {
  ResidentMoveInOutRepository({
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

  Future<List<ResidentMoveApplication>> loadApplications({
    String? search,
    String? requestType,
    String? ownerTenant,
    String? fromDate,
    String? toDate,
  }) async {
    final query = <String, String>{
      if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
      if (requestType?.isNotEmpty == true) 'requestType': requestType!,
      if (ownerTenant?.isNotEmpty == true) 'ownerTenant': ownerTenant!,
      if (fromDate?.isNotEmpty == true) 'fromDate': fromDate!,
      if (toDate?.isNotEmpty == true) 'toDate': toDate!,
    };
    final response = await _request(
      'GET',
      _endpoint('me/move-in-out', query: query),
    );
    if (response is! List) {
      throw const ResidentMoveInOutException(
        'The server returned an invalid Move In/Out list.',
      );
    }
    try {
      return response.map(ResidentMoveApplication.fromJson).toList();
    } on FormatException catch (error) {
      throw ResidentMoveInOutException(
        'Invalid Move In/Out response: ${error.message}',
      );
    }
  }

  Future<List<ResidentMoveChecklistItem>> loadChecklist({
    required String ownerTenant,
    required String requestType,
  }) async {
    final response = await _request(
      'GET',
      _endpoint(
        'me/move-in-out/checklist',
        query: {
          'ownerTenant': ownerTenant,
          'requestType': requestType,
        },
      ),
    );
    if (response is! List) {
      throw const ResidentMoveInOutException(
        'The server returned an invalid Move In/Out checklist.',
      );
    }
    try {
      return response.map(ResidentMoveChecklistItem.fromJson).toList();
    } on FormatException catch (error) {
      throw ResidentMoveInOutException(
        'Invalid Move In/Out checklist: ${error.message}',
      );
    }
  }

  Future<ResidentMoveEligibility> loadEligibility({
    String? excludeApplicationId,
    required String applicationType,
  }) async {
    final query = <String, String>{
      'applicationType': applicationType,
      if (excludeApplicationId?.isNotEmpty == true)
        'excludeApplicationId': excludeApplicationId!,
    };
    final response = await _request(
      'GET',
      _endpoint('me/move-in-out/unit-eligibility', query: query),
    );
    try {
      return ResidentMoveEligibility.fromJson(response);
    } on FormatException catch (error) {
      throw ResidentMoveInOutException(
        'Invalid Move In/Out eligibility response: ${error.message}',
      );
    }
  }

  Future<ResidentMoveApplication> createApplication(
    ResidentMoveApplicationPayload payload,
  ) async {
    final response = await _request(
      'POST',
      _endpoint('me/move-in-out'),
      body: payload.toJson(),
    );
    return _parseApplication(response);
  }

  Future<ResidentMoveApplication> updateApplication(
    String id,
    ResidentMoveApplicationPayload payload,
  ) async {
    final response = await _request(
      'PATCH',
      _endpoint('me/move-in-out/${Uri.encodeComponent(id)}'),
      body: payload.toJson(),
    );
    return _parseApplication(response);
  }

  Future<Object?> _request(
    String method,
    Uri uri, {
    Map<String, Object?>? body,
  }) async {
    final session = await _readResidentSession();
    final request = http.Request(method, uri)
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer ${session.accessToken}',
        if (body != null) 'Content-Type': 'application/json',
      });
    if (body != null) request.body = jsonEncode(body);

    late final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 45)),
      );
    } on TimeoutException {
      throw const ResidentMoveInOutException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const ResidentMoveInOutException(
        'Could not connect. Check your connection and try again.',
      );
    }

    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw const ResidentMoveInOutException(
            'The server returned an invalid Move In/Out response.',
          );
        }
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ResidentMoveInOutException(
        _errorMessage(decoded, response.statusCode),
      );
    }
    return decoded;
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const ResidentMoveInOutException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const ResidentMoveInOutException(
          'Move In/Out is available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw ResidentMoveInOutException(error.message);
    }
  }

  ResidentMoveApplication _parseApplication(Object? response) {
    try {
      return ResidentMoveApplication.fromJson(response);
    } on FormatException catch (error) {
      throw ResidentMoveInOutException(
        'Invalid Move In/Out response: ${error.message}',
      );
    }
  }

  Uri _endpoint(String path, {Map<String, String>? query}) {
    final endpoint = ApiConfig.endpoint(path, baseUrl: _baseUrl);
    return query == null || query.isEmpty
        ? endpoint
        : endpoint.replace(queryParameters: query);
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
    return 'Move In/Out request failed ($statusCode).';
  }
}
