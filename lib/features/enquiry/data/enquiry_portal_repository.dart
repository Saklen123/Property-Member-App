import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'enquiry_project_models.dart';

class EnquiryPortalException implements Exception {
  const EnquiryPortalException(this.message);

  final String message;

  @override
  String toString() => message;
}

class EnquiryPortalRepository {
  EnquiryPortalRepository({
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

  Future<List<EnquiryProject>> loadActiveProjects() async {
    final uri = ApiConfig.endpoint(
      'public/projects',
      baseUrl: _baseUrl,
    ).replace(queryParameters: const {'status': 'Active'});
    final response = await _send(
      http.Request('GET', uri)..headers['Accept'] = 'application/json',
      action: 'load ongoing projects',
    );
    final decoded = _decode(response, dataName: 'projects');
    _throwIfFailed(response, decoded, action: 'load ongoing projects');
    if (decoded is! List) {
      throw const EnquiryPortalException(
        'The server returned invalid project data.',
      );
    }

    final projects = <EnquiryProject>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        projects.add(EnquiryProject.fromJson(decoded[index]));
      } on FormatException catch (error) {
        throw EnquiryPortalException(
          'Invalid project response at item ${index + 1}: ${error.message}',
        );
      }
    }
    return List.unmodifiable(projects);
  }

  Future<EnquiryProject> loadProject(String projectId) async {
    final response = await _send(
      http.Request(
        'GET',
        ApiConfig.endpoint(
          'public/projects/${Uri.encodeComponent(projectId)}',
          baseUrl: _baseUrl,
        ),
      )..headers['Accept'] = 'application/json',
      action: 'load project details',
    );
    final decoded = _decode(response, dataName: 'project details');
    _throwIfFailed(response, decoded, action: 'load project details');
    try {
      return EnquiryProject.fromJson(decoded);
    } on FormatException {
      throw const EnquiryPortalException(
        'The server returned invalid project details.',
      );
    }
  }

  Future<AuthSession> registerEnquiry({
    required String fullName,
    required String phone,
    required String email,
    required List<String> selectedProjectIds,
    required String password,
  }) async {
    final response = await _send(
      http.Request(
        'POST',
        ApiConfig.endpoint('auth/register-enquiry', baseUrl: _baseUrl),
      )
        ..headers.addAll({
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        })
        ..body = jsonEncode({
          'fullName': fullName.trim(),
          'phone': phone.trim(),
          'email': email.trim().toLowerCase(),
          'password': password,
          'selectedProjectIds': selectedProjectIds,
          'source': 'signup_enquiry',
        }),
      action: 'create your enquiry account',
    );
    final decoded = _decode(response, dataName: 'account');
    _throwIfFailed(
      response,
      decoded,
      action: 'create your enquiry account',
    );
    if (decoded is! Map<String, dynamic>) {
      throw const EnquiryPortalException(
        'The server returned an invalid enquiry account.',
      );
    }

    final accessToken = decoded['accessToken'];
    final refreshToken = decoded['refreshToken'];
    final role = decoded['role'];
    final name = decoded['name'];
    final responseEmail = decoded['email'];
    if (accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty ||
        role != 'NEW_ENQUIRY' ||
        name is! String ||
        responseEmail is! String) {
      throw const EnquiryPortalException(
        'The server returned an incomplete enquiry session.',
      );
    }

    final session = AuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      profile: AuthProfile(
        key: 'enquiry:${responseEmail.toLowerCase()}',
        role: role,
        label: name,
        sublabel: 'Ongoing projects',
      ),
      requiresPasswordChange: false,
    );
    try {
      await _sessionStore.save(session);
    } on AuthException catch (error) {
      throw EnquiryPortalException(error.message);
    }
    return session;
  }

  Future<AuthSession> readEnquirySession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const EnquiryPortalException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.enquiry) {
        throw const EnquiryPortalException(
          'The enquiry portal is only available to enquiry accounts.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw EnquiryPortalException(error.message);
    }
  }

  Future<String> loadEnquiryUserName() async {
    final session = await readEnquirySession();
    final response = await _send(
      http.Request(
        'GET',
        ApiConfig.endpoint('auth/me', baseUrl: _baseUrl),
      )..headers.addAll({
          'Accept': 'application/json',
          'Authorization': 'Bearer ${session.accessToken}',
        }),
      action: 'load your enquiry profile',
    );
    final decoded = _decode(response, dataName: 'profile');
    _throwIfFailed(response, decoded, action: 'load your enquiry profile');
    if (decoded is! Map<String, dynamic> ||
        decoded['role'] != 'NEW_ENQUIRY' ||
        decoded['name'] is! String) {
      throw const EnquiryPortalException(
        'The server returned an invalid enquiry profile.',
      );
    }
    return decoded['name'] as String;
  }

  Future<void> signOut() async {
    try {
      await _sessionStore.clear();
    } on AuthException catch (error) {
      throw EnquiryPortalException(error.message);
    }
  }

  Future<http.Response> _send(
    http.BaseRequest request, {
    required String action,
  }) async {
    try {
      return await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 25)),
      );
    } on TimeoutException {
      throw EnquiryPortalException(
        'The request to $action timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw EnquiryPortalException(
        'Could not connect to $action. Check your connection.',
      );
    }
  }

  Object? _decode(http.Response response, {required String dataName}) {
    try {
      return jsonDecode(response.body);
    } on FormatException {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        throw EnquiryPortalException(
          'The server returned invalid $dataName data.',
        );
      }
      return null;
    }
  }

  void _throwIfFailed(
    http.Response response,
    Object? decoded, {
    required String action,
  }) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw EnquiryPortalException(
        _errorMessage(decoded, response.statusCode, action: action),
      );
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
