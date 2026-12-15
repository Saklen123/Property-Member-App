import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'accounts_models.dart';

class AccountsException implements Exception {
  const AccountsException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AccountsRepository {
  AccountsRepository({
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

  Future<List<ResidentAccountInvoice>> loadInvoices({
    String? status,
    String? from,
    String? to,
    String? search,
  }) async {
    final value = await _request(
      'invoices',
      query: {
        if (status != null && status != 'All Payment Status') 'status': status,
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
    final list = _readList(value, 'invoices');
    try {
      return list.map(ResidentAccountInvoice.fromJson).toList(growable: false);
    } on FormatException catch (error) {
      throw AccountsException('Invalid invoices response: ${error.message}');
    }
  }

  Future<ResidentAccountInvoiceDocument> loadInvoiceDocument(
    String invoiceId,
  ) async {
    final value = await _request(
      'invoices/${Uri.encodeComponent(invoiceId)}/document',
      query: const {},
    );
    try {
      return ResidentAccountInvoiceDocument.fromJson(value);
    } on FormatException catch (error) {
      throw AccountsException(
        'Invalid invoice document response: ${error.message}',
      );
    }
  }

  Future<ResidentAccountReceipts> loadReceipts({
    String? from,
    String? to,
    String? search,
  }) async {
    final value = await _request(
      'receipts',
      query: {
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
    try {
      return ResidentAccountReceipts.fromJson(value);
    } on FormatException catch (error) {
      throw AccountsException('Invalid receipts response: ${error.message}');
    }
  }

  Future<ResidentAccountLedger> loadLedger({
    String? from,
    String? to,
    String? search,
    String type = 'ALL',
  }) async {
    final value = await _request(
      'ledger',
      query: {
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
        if (search != null && search.isNotEmpty) 'search': search,
        'type': type,
      },
    );
    try {
      return ResidentAccountLedger.fromJson(value);
    } on FormatException catch (error) {
      throw AccountsException('Invalid ledger response: ${error.message}');
    }
  }

  Future<Object?> _request(
    String path, {
    required Map<String, String> query,
  }) async {
    final session = await _readResidentSession();
    final endpoint = ApiConfig.endpoint('me/$path', baseUrl: _baseUrl);
    final request = http.Request(
      'GET',
      query.isEmpty ? endpoint : endpoint.replace(queryParameters: query),
    )..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer ${session.accessToken}',
      });

    late final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 45)),
      );
    } on TimeoutException {
      throw const AccountsException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const AccountsException(
        'Could not connect to your account. Check your connection.',
      );
    }

    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw const AccountsException(
            'The server returned invalid account data.',
          );
        }
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AccountsException(_errorMessage(decoded, response.statusCode));
    }
    return decoded;
  }

  List<Object?> _readList(Object? value, String key) {
    final payload = value is Map<String, dynamic> && value.containsKey('data')
        ? value['data']
        : value;
    if (payload is List) return payload.cast<Object?>();
    if (payload is Map<String, dynamic>) {
      final result = payload[key] ?? payload['items'] ?? payload['invoices'];
      if (result is List) return result.cast<Object?>();
    }
    throw AccountsException(
      'The server returned invalid $key data.',
    );
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const AccountsException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const AccountsException(
          'Accounts are available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw AccountsException(error.message);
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
    return 'Could not load account data ($statusCode).';
  }
}
