import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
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
    required this.publishedAt,
  });

  final String id;
  final String version;
  final String title;
  final String content;
  final DateTime? publishedAt;

  factory ResidentUserAgreement.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected an agreement object.');
    }
    return ResidentUserAgreement(
      id: _requiredString(value, 'id', 'agreement'),
      version: _requiredString(value, 'version', 'agreement'),
      title: _requiredString(value, 'title', 'agreement'),
      content: _plainTextFromHtml(
        _requiredString(value, 'content', 'agreement'),
      ),
      publishedAt: _optionalDate(value, 'publishedAt', 'agreement'),
    );
  }
}

class ResidentUserAgreementStatus {
  const ResidentUserAgreementStatus({
    required this.accepted,
    required this.agreement,
  });

  final bool accepted;
  final ResidentUserAgreement? agreement;

  factory ResidentUserAgreementStatus.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected an agreement status object.');
    }
    final accepted = value['accepted'];
    if (accepted is! bool) {
      throw const FormatException('Invalid "accepted" in agreement status.');
    }
    final agreementValue = value['agreement'];
    return ResidentUserAgreementStatus(
      accepted: accepted,
      agreement: agreementValue == null
          ? null
          : ResidentUserAgreement.fromJson(agreementValue),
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

  Future<void> accept(String agreementId) async {
    await _post(
      'user-agreement/resident/accept/${Uri.encodeComponent(agreementId)}',
    );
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

String _plainTextFromHtml(String content) {
  final withoutTags = content
      .replaceAll(
        RegExp(r'<(script|style)\b[^>]*>[\s\S]*?</\1>', caseSensitive: false),
        '',
      )
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<li\b[^>]*>', caseSensitive: false), '\n• ')
      .replaceAll(RegExp(r'</li\s*>', caseSensitive: false), '\n')
      .replaceAll(
        RegExp(
          r'</(p|div|h[1-6]|section|article|blockquote|tr)\s*>',
          caseSensitive: false,
        ),
        '\n',
      )
      .replaceAll(RegExp(r'<hr\b[^>]*>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), '');

  const namedEntities = {
    'amp': '&',
    'apos': "'",
    'bull': '•',
    'copy': '©',
    'gt': '>',
    'hellip': '…',
    'ldquo': '“',
    'lsquo': '‘',
    'lt': '<',
    'mdash': '—',
    'nbsp': ' ',
    'ndash': '–',
    'quot': '"',
    'rdquo': '”',
    'reg': '®',
    'rsquo': '’',
    'trade': '™',
  };
  final decoded = withoutTags.replaceAllMapped(
    RegExp(r'&(#x[0-9a-f]+|#\d+|[a-z][a-z0-9]+);', caseSensitive: false),
    (match) {
      final entity = match.group(1)!.toLowerCase();
      final namedValue = namedEntities[entity];
      if (namedValue != null) return namedValue;
      if (entity.startsWith('#x')) {
        final codePoint = int.tryParse(entity.substring(2), radix: 16);
        return codePoint == null ||
                codePoint < 0 ||
                codePoint > 0x10ffff
            ? '\uFFFD'
            : String.fromCharCode(codePoint);
      }
      if (entity.startsWith('#')) {
        final codePoint = int.tryParse(entity.substring(1));
        return codePoint == null ||
                codePoint < 0 ||
                codePoint > 0x10ffff
            ? '\uFFFD'
            : String.fromCharCode(codePoint);
      }
      return match[0]!;
    },
  );
  return decoded
      .replaceAll('\r\n', '\n')
      .replaceAll(RegExp(r'[ \t]*\n[ \t]*'), '\n')
      .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}
