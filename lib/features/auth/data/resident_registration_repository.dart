import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import 'resident_registration_models.dart';

class ResidentRegistrationException implements Exception {
  const ResidentRegistrationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ResidentRegistrationRepository {
  ResidentRegistrationRepository({
    http.Client? client,
    Uri? baseUrl,
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null,
        _baseUrl = baseUrl ?? Uri.parse(ApiConfig.baseUrl);

  final http.Client _client;
  final bool _ownsClient;
  final Uri _baseUrl;

  void close() {
    if (_ownsClient) _client.close();
  }

  Future<List<RegistrationSociety>> loadSocieties() async {
    final response = await _send(
      http.Request(
        'GET',
        ApiConfig.endpoint('auth/register/societies', baseUrl: _baseUrl),
      )..headers['Accept'] = 'application/json',
      action: 'load societies',
    );
    final decoded = _decode(response, dataName: 'society');
    _throwIfFailed(response, decoded, action: 'load societies');
    if (decoded is! List) {
      throw const ResidentRegistrationException(
        'The server returned invalid society data.',
      );
    }

    final societies = <RegistrationSociety>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        societies.add(RegistrationSociety.fromJson(decoded[index]));
      } on FormatException catch (error) {
        throw ResidentRegistrationException(
          'Invalid society response at item ${index + 1}: ${error.message}',
        );
      }
    }
    return List.unmodifiable(societies);
  }

  Future<List<RegistrationUnit>> loadUnits(String societyId) async {
    final uri = ApiConfig.endpoint(
      'auth/register/units',
      baseUrl: _baseUrl,
    ).replace(queryParameters: {'societyId': societyId});
    final response = await _send(
      http.Request('GET', uri)..headers['Accept'] = 'application/json',
      action: 'load units',
    );
    final decoded = _decode(response, dataName: 'unit');
    _throwIfFailed(response, decoded, action: 'load units');
    if (decoded is! List) {
      throw const ResidentRegistrationException(
        'The server returned invalid unit data.',
      );
    }

    final units = <RegistrationUnit>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        units.add(RegistrationUnit.fromJson(decoded[index]));
      } on FormatException catch (error) {
        throw ResidentRegistrationException(
          'Invalid unit response at item ${index + 1}: ${error.message}',
        );
      }
    }
    units.sort((first, second) {
      int group(RegistrationUnit unit) =>
          switch (unit.unitCategory.toUpperCase()) {
            'SHOP' => 1,
            'OFFICE' => 2,
            _ => 0,
          };
      final groupComparison = group(first).compareTo(group(second));
      if (groupComparison != 0) return groupComparison;
      if (group(first) == 1 || group(first) == 2) {
        return first.number
            .toLowerCase()
            .compareTo(second.number.toLowerCase());
      }
      final blockComparison = (first.blockName ?? '')
          .toLowerCase()
          .compareTo((second.blockName ?? '').toLowerCase());
      if (blockComparison != 0) return blockComparison;
      return first.number.toLowerCase().compareTo(second.number.toLowerCase());
    });
    return List.unmodifiable(units);
  }

  Future<ResidentRegistrationResult> registerResident({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String confirmPassword,
    required String societyId,
    required String unitId,
    required String membershipType,
    String? intercom,
  }) async {
    final body = <String, Object?>{
      'fullName': fullName.trim(),
      'email': email.trim().toLowerCase(),
      'phone': phone.trim(),
      'password': password,
      'confirmPassword': confirmPassword,
      'societyId': societyId,
      'unitId': unitId,
      'type': membershipType,
    };
    final normalizedIntercom = intercom?.trim();
    if (normalizedIntercom?.isNotEmpty == true) {
      body['intercom'] = normalizedIntercom;
    }

    final response = await _send(
      http.Request(
        'POST',
        ApiConfig.endpoint('auth/register', baseUrl: _baseUrl),
      )
        ..headers.addAll({
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        })
        ..body = jsonEncode(body),
      action: 'submit registration',
    );
    final decoded = _decode(response, dataName: 'registration');
    _throwIfFailed(response, decoded, action: 'submit registration');
    try {
      return ResidentRegistrationResult.fromJson(decoded);
    } on FormatException {
      throw const ResidentRegistrationException(
        'The server returned an invalid registration result.',
      );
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
      throw ResidentRegistrationException(
        'The request to $action timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw ResidentRegistrationException(
        'Could not connect to $action. Check your connection.',
      );
    }
  }

  Object? _decode(http.Response response, {required String dataName}) {
    try {
      return jsonDecode(response.body);
    } on FormatException {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        throw ResidentRegistrationException(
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
      throw ResidentRegistrationException(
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
