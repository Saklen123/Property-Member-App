import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'resident_offers_models.dart';

class ResidentOffersException implements Exception {
  const ResidentOffersException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ResidentOffersRepository {
  ResidentOffersRepository({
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

  Future<List<ResidentOffer>> loadActiveOffers() => _loadBanners(
        'ads/resident/active',
        typeLabel: 'offers',
        errorLabel: 'active offers',
      );

  Future<List<ResidentOffer>> loadPopupBanners() => _loadBanners(
        'ads/resident/popup',
        typeLabel: 'popup ads',
        errorLabel: 'popup ads',
      );

  Future<List<ResidentOffer>> _loadBanners(
    String path, {
    required String typeLabel,
    required String errorLabel,
  }) async {
    final session = await _readResidentSession();
    final request = http.Request(
      'GET',
      ApiConfig.endpoint(path, baseUrl: _baseUrl),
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
        throw const ResidentOffersException(
          'The server returned invalid ads data.',
        );
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ResidentOffersException(
        _errorMessage(decoded, response.statusCode, errorLabel),
      );
    }
    if (decoded is! List) {
      throw const ResidentOffersException(
        'The server returned invalid ads data.',
      );
    }

    final offers = <ResidentOffer>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        offers.add(ResidentOffer.fromJson(decoded[index]));
      } on FormatException catch (error) {
        throw ResidentOffersException(
          'Invalid $typeLabel response at item ${index + 1}: ${error.message}',
        );
      }
    }
    return offers;
  }

  Future<http.Response> _send(http.BaseRequest request) async {
    try {
      return await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 30)),
      );
    } on TimeoutException {
      throw const ResidentOffersException(
        'The ads request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const ResidentOffersException(
        'Could not connect to the ads service. Check your connection.',
      );
    }
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const ResidentOffersException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const ResidentOffersException(
          'Offers are available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw ResidentOffersException(error.message);
    }
  }

  String _errorMessage(Object? response, int statusCode, String label) {
    if (response is Map<String, dynamic>) {
      final message = response['message'];
      if (message is String && message.isNotEmpty) return message;
      if (message is List) {
        final messages = message.whereType<String>().toList();
        if (messages.isNotEmpty) return messages.join(', ');
      }
    }
    return 'Could not load $label ($statusCode).';
  }
}
