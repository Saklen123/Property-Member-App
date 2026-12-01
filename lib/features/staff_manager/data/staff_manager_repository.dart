import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';

class ResidentStaffMember {
  const ResidentStaffMember({
    required this.id,
    required this.code,
    required this.name,
    required this.designation,
    required this.department,
    required this.phone,
    required this.startDate,
    required this.category,
    required this.status,
    required this.unitNumber,
    required this.unitBlockName,
    required this.unitNumbers,
    required this.shiftNames,
  });

  final String id;
  final String code;
  final String name;
  final String? designation;
  final String? department;
  final String? phone;
  final String startDate;
  final String category;
  final String status;
  final String? unitNumber;
  final String? unitBlockName;
  final List<String> unitNumbers;
  final List<String> shiftNames;

  factory ResidentStaffMember.fromJson(Object? value) {
    final json = _requireObject(value, 'staff member');
    final status = _requireString(json, 'status', 'staff member');
    if (!const {
      'ACTIVE',
      'TEMPORARY',
      'RETIRED',
      'BLACKLISTED',
    }.contains(status)) {
      throw FormatException('Unknown staff status: $status');
    }

    return ResidentStaffMember(
      id: _requireString(json, 'id', 'staff member'),
      code: _requireString(json, 'code', 'staff member'),
      name: _requireString(json, 'name', 'staff member'),
      designation: _optionalString(json, 'designation'),
      department: _optionalString(json, 'department'),
      phone: _optionalString(json, 'phone'),
      startDate: _requireString(json, 'startDate', 'staff member'),
      category: _requireString(json, 'category', 'staff member'),
      status: status,
      unitNumber: _optionalString(json, 'unitNumber'),
      unitBlockName: _optionalString(json, 'unitBlockName'),
      unitNumbers: _optionalStringList(json, 'unitNumbers'),
      shiftNames: _optionalStringList(json, 'shiftNames'),
    );
  }

  String get unitLabel {
    if (unitNumber == null || unitNumber!.isEmpty) return '—';
    final block = unitBlockName?.trim();
    return block == null || block.isEmpty ? unitNumber! : '$block-$unitNumber';
  }
}

class StaffManagerException implements Exception {
  const StaffManagerException(this.message);

  final String message;

  @override
  String toString() => message;
}

class StaffManagerRepository {
  StaffManagerRepository({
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

  Future<List<ResidentStaffMember>> loadMyStaff() async {
    final session = await _readResidentSession();
    final request = http.Request(
      'GET',
      ApiConfig.endpoint('me/staff-manager', baseUrl: _baseUrl),
    )..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer ${session.accessToken}',
      });

    late final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 30)),
      );
    } on TimeoutException {
      throw const StaffManagerException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const StaffManagerException(
        'Could not load household staff. Check your connection.',
      );
    }

    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw const StaffManagerException(
            'The server returned invalid staff data.',
          );
        }
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StaffManagerException(
        _errorMessage(decoded, response.statusCode),
      );
    }
    if (decoded is! List) {
      throw const StaffManagerException(
        'The server returned invalid household staff data.',
      );
    }

    final staff = <ResidentStaffMember>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        staff.add(ResidentStaffMember.fromJson(decoded[index]));
      } on FormatException catch (error) {
        throw StaffManagerException(
          'Invalid staff response at item ${index + 1}: ${error.message}',
        );
      }
    }
    return staff;
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const StaffManagerException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const StaffManagerException(
          'Staff Manager is available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw StaffManagerException(error.message);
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
    return 'Could not load household staff ($statusCode).';
  }
}

Map<String, dynamic> _requireObject(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
}

String _requireString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('Invalid "$key" in $context; expected a string.');
}

String? _optionalString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException('Invalid "$key"; expected a string or null.');
}

List<String> _optionalStringList(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return const [];
  if (value is! List || value.any((item) => item is! String)) {
    throw FormatException('Invalid "$key"; expected a list of strings.');
  }
  return value.cast<String>();
}
