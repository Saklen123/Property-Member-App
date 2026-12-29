import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'opinion_poll_models.dart';

class ResidentOpinionPollException implements Exception {
  const ResidentOpinionPollException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ResidentOpinionPollRepository {
  ResidentOpinionPollRepository({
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

  Future<List<ResidentOpinionPoll>> loadPolls({
    String filter = 'all',
  }) async {
    final session = await _readResidentSession();
    final response = await _send(
      'GET',
      _uri('opinion-polls/resident', {
        'filter': filter,
        if (session.profile.unitId?.isNotEmpty == true)
          'unitId': session.profile.unitId!,
      }),
      session,
    );
    final decoded = _decode(response);
    if (decoded is! List) {
      throw const ResidentOpinionPollException(
        'The server returned an invalid poll list.',
      );
    }
    try {
      return decoded.map(ResidentOpinionPoll.fromJson).toList(growable: false);
    } on FormatException catch (error) {
      throw ResidentOpinionPollException(
        'The server returned invalid poll data: ${error.message}',
      );
    }
  }

  Future<List<ResidentOpinionPollResponse>> loadMyResponses() async {
    final session = await _readResidentSession();
    final response = await _send(
      'GET',
      _uri('opinion-polls/resident/my-responses', {
        if (session.profile.unitId?.isNotEmpty == true)
          'unitId': session.profile.unitId!,
      }),
      session,
    );
    final decoded = _decode(response);
    if (decoded is! List) {
      throw const ResidentOpinionPollException(
        'The server returned an invalid response history.',
      );
    }
    try {
      return decoded
          .map(ResidentOpinionPollResponse.fromJson)
          .toList(growable: false);
    } on FormatException catch (error) {
      throw ResidentOpinionPollException(
        'The server returned invalid poll responses: ${error.message}',
      );
    }
  }

  Future<void> vote(String pollId, List<String> optionIds) async {
    final session = await _readResidentSession();
    final unitId = session.profile.unitId;
    if (unitId == null || unitId.isEmpty) {
      throw const ResidentOpinionPollException(
        'Select a unit before submitting your response.',
      );
    }
    await _send(
      'POST',
      _uri(
        'opinion-polls/resident/${Uri.encodeComponent(pollId)}/vote',
        const {},
      ),
      session,
      body: {'optionIds': optionIds, 'unitId': unitId},
    );
  }

  Uri _uri(String path, Map<String, String> query) {
    final endpoint = ApiConfig.endpoint(path, baseUrl: _baseUrl);
    return query.isEmpty ? endpoint : endpoint.replace(queryParameters: query);
  }

  Future<http.Response> _send(
    String method,
    Uri uri,
    AuthSession session, {
    Map<String, Object?>? body,
  }) async {
    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json'
      ..headers['Authorization'] = 'Bearer ${session.accessToken}';
    final societyId = session.profile.societyId;
    if (societyId?.isNotEmpty == true) {
      request.headers['X-Society-Id'] = societyId!;
    }
    final unitId = session.profile.unitId;
    if (unitId?.isNotEmpty == true) {
      request.headers['X-Unit-Id'] = unitId!;
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    try {
      final streamed = await _client.send(request).timeout(
            const Duration(seconds: 20),
          );
      final response = await http.Response.fromStream(streamed).timeout(
            const Duration(seconds: 20),
          );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ResidentOpinionPollException(_errorMessage(response));
      }
      return response;
    } on TimeoutException {
      throw const ResidentOpinionPollException(
        'The poll request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const ResidentOpinionPollException(
        'Could not connect to polls. Check your connection and try again.',
      );
    }
  }

  Object? _decode(http.Response response) {
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw const ResidentOpinionPollException(
        'The server returned an invalid poll response.',
      );
    }
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const ResidentOpinionPollException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const ResidentOpinionPollException(
          'Opinion polls are available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw ResidentOpinionPollException(error.message);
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
      // Use a generic HTTP message when the server body is not JSON.
    }
    return 'Poll request failed (${response.statusCode}).';
  }
}
