import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../../core/state/selected_flat.dart';
import 'auth_models.dart';
import 'auth_session_store.dart';

class ResidentProfile {
  const ResidentProfile({
    required this.name,
    required this.photoUrl,
    required this.unitId,
    required this.unitNumber,
    required this.blockName,
    required this.societyName,
    required this.unitCategory,
    this.membershipType,
  });

  final String name;
  final String? photoUrl;
  final String? unitId;
  final String? unitNumber;
  final String? blockName;
  final String? societyName;
  final String unitCategory;
  final String? membershipType;

  String get unitSummary {
    final number = unitNumber?.trim() ?? '';
    if (number.isEmpty) return 'Unit details unavailable';
    final category = unitCategory.toUpperCase();
    if (category == 'SHOP' || category == 'OFFICE') {
      return '${_capitalize(category)} $number';
    }
    final location = blockName?.trim().isNotEmpty == true
        ? blockName!.trim()
        : societyName?.trim() ?? '';
    return location.isEmpty ? 'Unit $number' : '$location • Unit $number';
  }

  factory ResidentProfile.fromJson({
    required Object? userValue,
    required Object? profileValue,
    required String? activeUnitId,
  }) {
    final user = _requireObject(userValue, 'current user');
    final profile = profileValue == null
        ? user
        : _requireObject(profileValue, 'resident profile');
    final profileName = _optionalString(profile, 'name')?.trim();
    final name = profileName?.isNotEmpty == true
        ? profileName!
        : _requireString(user, 'name', 'current user');
    final photoUrl = _optionalString(profile, 'profilePhotoUrl');
    final assignedUnits = user['assignedUnits'];
    if (assignedUnits is! List) {
      throw const FormatException(
        'Invalid assigned units in current user response.',
      );
    }

    Map<String, dynamic>? activeUnit;
    for (final item in assignedUnits) {
      final unit = _requireObject(item, 'assigned unit');
      if (unit['unitId'] == activeUnitId) {
        activeUnit = unit;
        break;
      }
    }

    return ResidentProfile(
      name: name,
      photoUrl: photoUrl,
      unitId: activeUnitId,
      unitNumber: activeUnit == null
          ? null
          : _requireString(activeUnit, 'unitNumber', 'assigned unit'),
      blockName:
          activeUnit == null ? null : _optionalString(activeUnit, 'blockName'),
      societyName: activeUnit == null
          ? null
          : _optionalString(activeUnit, 'societyName'),
      unitCategory: activeUnit == null
          ? 'FLAT'
          : _requireString(activeUnit, 'unitCategory', 'assigned unit'),
      membershipType: activeUnit == null
          ? null
          : _optionalString(activeUnit, 'residentType'),
    );
  }

  void applyToHeader() {
    SelectedFlat.residentName.value = name;
    SelectedFlat.profilePhotoUrl.value = photoUrl;
    if (unitNumber == null) {
      SelectedFlat.set(flatName: '', towerName: '', category: 'FLAT');
      return;
    }
    SelectedFlat.set(
      flatName: unitNumber!,
      towerName: blockName?.trim().isNotEmpty == true
          ? blockName!.trim()
          : societyName?.trim() ?? '',
      category: unitCategory,
    );
  }
}

class ResidentProfileException implements Exception {
  const ResidentProfileException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ResidentProfileRepository {
  ResidentProfileRepository({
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

  Future<ResidentProfile> load() async {
    final session = await _residentSession();
    final userValue = await _requestJson(
      'GET',
      'auth/me',
      session.accessToken,
      action: 'load your resident details',
    );

    try {
      final residentProfile = ResidentProfile.fromJson(
        userValue: userValue,
        profileValue: null,
        activeUnitId: session.profile.unitId,
      );
      residentProfile.applyToHeader();
      return residentProfile;
    } on FormatException catch (error) {
      throw ResidentProfileException(
        'The server returned invalid resident profile data: ${error.message}',
      );
    }
  }

  Future<String> uploadProfilePhoto(PlatformFile file) async {
    final session = await _residentSession();
    if (_imageMimeType(file.name) == null) {
      throw const ResidentProfileException(
        'Choose a JPG, PNG, GIF, HEIC, or WebP image for your profile photo.',
      );
    }
    late final int? fileSize;
    try {
      fileSize = await file.length();
    } on FileSystemException {
      throw const ResidentProfileException(
        'Could not read the selected photo. Please choose it again.',
      );
    }
    if (fileSize == null || fileSize <= 0) {
      throw const ResidentProfileException(
        'The selected photo could not be read. Please choose it again.',
      );
    }
    if (fileSize > 10 * 1024 * 1024) {
      throw const ResidentProfileException(
        'Profile photos must be 10 MB or smaller.',
      );
    }

    try {
      final upload = http.MultipartRequest(
        'POST',
        ApiConfig.endpoint('me/profile-photo', baseUrl: _baseUrl),
      )
        ..headers.addAll({
          'Accept': 'application/json',
          'Authorization': 'Bearer ${session.accessToken}',
        })
        ..files.add(
          http.MultipartFile(
            'file',
            file.xFile.openRead(),
            fileSize,
            filename: file.name,
          ),
        );
      final response = await _send(upload, action: 'upload your photo');
      final uploaded = _decodeResponse(response, 'photo upload');
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ResidentProfileException(
          _errorMessage(uploaded, response.statusCode, 'upload your photo'),
        );
      }
      final uploadedPhoto = _requireObject(uploaded, 'photo upload');
      final savedUrl = _requireString(
        uploadedPhoto,
        'profilePhotoUrl',
        'photo upload',
      );
      SelectedFlat.profilePhotoUrl.value = savedUrl;
      return savedUrl;
    } on FormatException catch (error) {
      throw ResidentProfileException(
        'Invalid profile photo response: ${error.message}',
      );
    } on FileSystemException {
      throw const ResidentProfileException(
        'Could not read the selected photo. Please choose it again.',
      );
    }
  }

  Future<void> removeProfilePhoto() async {
    final session = await _residentSession();
    final response = await _send(
      http.Request(
        'DELETE',
        ApiConfig.endpoint('me/profile-photo', baseUrl: _baseUrl),
      )..headers.addAll({
          'Accept': 'application/json',
          'Authorization': 'Bearer ${session.accessToken}',
        }),
      action: 'remove your profile photo',
    );
    final decoded = _decodeResponse(response, 'profile photo removal');
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ResidentProfileException(
        _errorMessage(
          decoded,
          response.statusCode,
          'remove your profile photo',
        ),
      );
    }

    if (decoded != null) {
      final result = _requireObject(decoded, 'profile photo removal');
      if (result.containsKey('profilePhotoUrl') &&
          _optionalString(result, 'profilePhotoUrl') != null) {
        throw const ResidentProfileException(
          'The server did not remove your profile photo.',
        );
      }
    }
    SelectedFlat.profilePhotoUrl.value = null;
  }

  Future<Object?> _requestJson(
    String method,
    String path,
    String token, {
    Map<String, String>? query,
    Map<String, Object?>? body,
    required String action,
  }) async {
    var uri = ApiConfig.endpoint(path, baseUrl: _baseUrl);
    if (query != null) uri = uri.replace(queryParameters: query);
    final request = http.Request(method, uri)
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      });
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final response = await _send(request, action: action);
    final decoded = _decodeResponse(response, action);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ResidentProfileException(
        _errorMessage(decoded, response.statusCode, action),
      );
    }
    return decoded;
  }

  Future<http.Response> _send(
    http.BaseRequest request, {
    required String action,
  }) async {
    try {
      return await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 30)),
      );
    } on TimeoutException {
      throw ResidentProfileException(
        'The request to $action timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw ResidentProfileException(
        'Could not connect to $action. Check your connection.',
      );
    }
  }

  Object? _decodeResponse(http.Response response, String action) {
    try {
      return jsonDecode(response.body);
    } on FormatException {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        throw ResidentProfileException(
          'The server returned invalid data while trying to $action.',
        );
      }
      return null;
    }
  }

  Future<AuthSession> _residentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const ResidentProfileException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const ResidentProfileException(
          'Resident profile details are only available to resident accounts.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw ResidentProfileException(error.message);
    }
  }

  String _errorMessage(Object? response, int statusCode, String action) {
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

Map<String, dynamic> _requireObject(Object? value, String context) {
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected an object for $context.');
}

String _requireString(
  Map<String, dynamic> value,
  String key,
  String context,
) {
  final item = value[key];
  if (item is String && item.isNotEmpty) return item;
  throw FormatException('Invalid "$key" in $context; expected a string.');
}

String? _optionalString(Map<String, dynamic> value, String key) {
  final item = value[key];
  if (item == null || item is String) return item as String?;
  throw FormatException('Invalid "$key"; expected a string or null.');
}

String? _imageMimeType(String name) =>
    switch (name.split('.').last.toLowerCase()) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      'heic' || 'heif' => 'image/heic',
      _ => null,
    };

String _capitalize(String value) =>
    '${value[0]}${value.substring(1).toLowerCase()}';
