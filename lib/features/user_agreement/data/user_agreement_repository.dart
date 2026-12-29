import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../../core/utils/html_to_plain_text.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';

class ResidentUserAgreementException implements Exception {
  const ResidentUserAgreementException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ResidentUserAgreement {
  const ResidentUserAgreement({
    required this.id,
    required this.version,
    required this.title,
    required this.content,
    required this.htmlContent,
    required this.publishedAt,
  });

  final String id;
  final String version;
  final String title;
  final String content;
  final String htmlContent;
  final DateTime? publishedAt;

  factory ResidentUserAgreement.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected an agreement object.');
    }
    final htmlContent = _requiredString(value, 'content', 'agreement');
    return ResidentUserAgreement(
      id: _requiredString(value, 'id', 'agreement'),
      version: _requiredString(value, 'version', 'agreement'),
      title: _requiredString(value, 'title', 'agreement'),
      content: htmlToPlainText(htmlContent),
      htmlContent: htmlContent,
      publishedAt: _optionalDate(value, 'publishedAt', 'agreement'),
    );
  }
}

class ResidentUserAgreementAcceptance {
  const ResidentUserAgreementAcceptance({
    this.acceptedAt,
    this.memberType,
  });

  final DateTime? acceptedAt;
  final String? memberType;

  factory ResidentUserAgreementAcceptance.fromJson(Object? value) {
    if (value == null) return const ResidentUserAgreementAcceptance();
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected an agreement acceptance object.');
    }
    return ResidentUserAgreementAcceptance(
      acceptedAt: _optionalDate(value, 'acceptedAt', 'agreement acceptance'),
      memberType: _optionalString(value, 'memberType', 'agreement acceptance'),
    );
  }
}

class ResidentUserAgreementStatus {
  const ResidentUserAgreementStatus({
    required this.accepted,
    required this.agreement,
    this.acceptance = const ResidentUserAgreementAcceptance(),
  });

  final bool accepted;
  final ResidentUserAgreement? agreement;
  final ResidentUserAgreementAcceptance acceptance;

  factory ResidentUserAgreementStatus.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected an agreement status object.');
    }
    final accepted = value['accepted'] ?? value['acceptedCurrentVersion'];
    if (accepted is! bool) {
      throw const FormatException('Invalid "accepted" in agreement status.');
    }
    final agreementValue = value['agreement'];
    return ResidentUserAgreementStatus(
      accepted: accepted,
      agreement: agreementValue == null
          ? null
          : ResidentUserAgreement.fromJson(agreementValue),
      acceptance: ResidentUserAgreementAcceptance.fromJson(
        value['acceptance'],
      ),
    );
  }
}

class ResidentUserAgreementRepository {
  ResidentUserAgreementRepository({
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

  Future<ResidentUserAgreementStatus> loadStatus() async {
    final response = await _get('user-agreement/resident/acceptance-status');
    try {
      return ResidentUserAgreementStatus.fromJson(response);
    } on FormatException catch (error) {
      throw ResidentUserAgreementException(
        'The server returned invalid agreement status: ${error.message}',
      );
    }
  }

  Future<ResidentUserAgreementAcceptance> accept(String agreementId) async {
    final response = await _post(
      'user-agreement/resident/accept/${Uri.encodeComponent(agreementId)}',
    );
    try {
      return ResidentUserAgreementAcceptance.fromJson(response);
    } on FormatException catch (error) {
      throw ResidentUserAgreementException(
        'The server returned invalid acceptance details: ${error.message}',
      );
    }
  }

  Future<Object?> _get(String path) async => _request('GET', path, body: null);

  Future<Object?> _post(String path) async =>
      _request('POST', path, body: const <String, Object?>{});

  Future<Object?> _request(
    String method,
    String path, {
    required Map<String, Object?>? body,
  }) async {
    final session = await _residentSession();
    final request = http.Request(
      method,
      ApiConfig.endpoint(path, baseUrl: _baseUrl),
    )
      ..headers['Accept'] = 'application/json'
      ..headers['Authorization'] = 'Bearer ${session.accessToken}';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    late final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 20)),
      ).timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const ResidentUserAgreementException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const ResidentUserAgreementException(
        'Could not connect to the agreement service.',
      );
    }

    final Object? decoded = response.body.isEmpty
        ? null
        : (() {
            try {
              return jsonDecode(response.body);
            } on FormatException {
              return null;
            }
          })();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ResidentUserAgreementException(
        _errorMessage(decoded, response.statusCode),
      );
    }
    return decoded;
  }

  Future<AuthSession> _residentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const ResidentUserAgreementException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const ResidentUserAgreementException(
          'User agreements are available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw ResidentUserAgreementException(error.message);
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
    return 'User agreement request failed ($statusCode).';
  }
}

String _requiredString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Invalid "$key" in $context.');
}

String? _optionalString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException('Invalid "$key" in $context.');
}

DateTime? _optionalDate(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('Invalid "$key" in $context.');
  }
  final date = DateTime.tryParse(value);
  if (date == null) throw FormatException('Invalid "$key" in $context.');
  return date;
}
