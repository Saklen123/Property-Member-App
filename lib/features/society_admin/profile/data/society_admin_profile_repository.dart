import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import '../../../auth/data/auth_models.dart';
import '../../../auth/data/auth_session_store.dart';
import '../../data/society_admin_api.dart';

class SocietyAdminProfile {
  const SocietyAdminProfile({
    required this.name,
    required this.buildingName,
    required this.email,
    required this.role,
    required this.phone,
    required this.profilePhotoUrl,
  });

  final String name;
  final String buildingName;
  final String email;
  final String role;
  final String? phone;
  final String? profilePhotoUrl;

  factory SocietyAdminProfile.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected an object for profile.');
    }

    String requiredString(String key) {
      final item = value[key];
      if (item is String && item.isNotEmpty) return item;
      throw FormatException('Invalid "$key" in profile.');
    }

    String? optionalString(String key) {
      final item = value[key];
      if (item == null || item is String) return item as String?;
      throw FormatException('Invalid "$key" in profile.');
    }

    return SocietyAdminProfile(
      name: requiredString('name'),
      buildingName: requiredString('buildingName'),
      email: requiredString('email'),
      role: requiredString('role'),
      phone: optionalString('phone'),
      profilePhotoUrl: optionalString('profilePhotoUrl'),
    );
  }
}

class SocietyAdminProfileRepository {
  SocietyAdminProfileRepository({
    SocietyAdminApi? api,
    AuthSessionStore? sessionStore,
    http.Client? uploadClient,
  })  : _api = api ?? SocietyAdminApi(),
        _sessionStore = sessionStore ?? SecureAuthSessionStore(),
        _uploadClient = uploadClient ?? http.Client(),
        _ownsUploadClient = uploadClient == null;

  final SocietyAdminApi _api;
  final AuthSessionStore _sessionStore;
  final http.Client _uploadClient;
  final bool _ownsUploadClient;

  static const _profilePhotoFolder = 'haventria/users/profile-photos';

  void close() {
    _api.close();
    if (_ownsUploadClient) _uploadClient.close();
  }

  Future<SocietyAdminProfile> load() async {
    try {
      final values = await Future.wait<Object?>([
        _api.get('auth/me'),
        _activeProfileLabel(),
      ]);
      final user = _requireObject(values[0], 'current user');
      final buildingName = values[1];
      if (buildingName is! String || buildingName.trim().isEmpty) {
        throw const FormatException('Invalid building name in active profile.');
      }
      return SocietyAdminProfile.fromJson({
        ...user,
        'buildingName': buildingName.trim(),
      });
    } on FormatException catch (error) {
      throw SocietyAdminApiException(
        'Invalid Society Admin profile response: ${error.message}',
      );
    }
  }

  Future<String> _activeProfileLabel() async {
    try {
      final session = await _sessionStore.read();
      if (session == null || session.profile.role != 'SOCIETY_ADMIN') {
        throw const SocietyAdminApiException(
          'Your Society Admin session is unavailable. Please sign in again.',
        );
      }
      final label = session.profile.label.trim();
      if (label.isEmpty) {
        throw const FormatException('Invalid building name in active profile.');
      }
      return label;
    } on AuthException catch (error) {
      throw SocietyAdminApiException(error.message);
    }
  }

  Future<String> uploadProfilePhoto(PlatformFile file) async {
    final mimeType = _imageMimeType(file.name);
    if (mimeType == null) {
      throw const SocietyAdminApiException(
        'Choose a JPG, PNG, GIF, HEIC, or WebP image for your profile photo.',
      );
    }

    final int? fileSize;
    try {
      fileSize = await file.length();
    } on FileSystemException {
      throw const SocietyAdminApiException(
        'Could not read the selected photo. Please choose it again.',
      );
    }
    if (fileSize == null || fileSize <= 0) {
      throw const SocietyAdminApiException(
        'The selected photo could not be read. Please choose it again.',
      );
    }
    if (fileSize > 10 * 1024 * 1024) {
      throw const SocietyAdminApiException(
        'Profile photos must be 10 MB or smaller.',
      );
    }

    final signatureValue = await _api.post(
      'uploads/sign?folder=${Uri.encodeQueryComponent(_profilePhotoFolder)}',
      {},
    );
    late final String cloudName;
    late final String apiKey;
    late final String uploadSignature;
    late final String folder;
    late final num timestamp;
    try {
      final signature = _requireObject(signatureValue, 'upload signature');
      cloudName = _requireString(signature, 'cloudName', 'upload signature');
      apiKey = _requireString(signature, 'apiKey', 'upload signature');
      final timestampValue = signature['timestamp'];
      if (timestampValue is! num) {
        throw const FormatException('Invalid "timestamp" in upload signature.');
      }
      timestamp = timestampValue;
      uploadSignature =
          _requireString(signature, 'signature', 'upload signature');
      folder = _requireString(signature, 'folder', 'upload signature');
    } on FormatException catch (error) {
      throw SocietyAdminApiException(
        'Invalid upload signature: ${error.message}',
      );
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.https(
        'api.cloudinary.com',
        '/v1_1/$cloudName/image/upload',
      ),
    )
      ..fields.addAll({
        'api_key': apiKey,
        'timestamp': timestamp.toString(),
        'signature': uploadSignature,
        'folder': folder,
      })
      ..files.add(
        http.MultipartFile(
          'file',
          file.xFile.openRead(),
          fileSize,
          filename: file.name,
        ),
      );

    late final http.Response response;
    try {
      final streamed = await _uploadClient
          .send(request)
          .timeout(const Duration(seconds: 45));
      response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 45));
    } on TimeoutException {
      throw const SocietyAdminApiException(
        'Photo upload timed out. Check your connection and try again.',
      );
    } on SocketException {
      throw const SocietyAdminApiException(
        'Could not connect to the photo upload service.',
      );
    } on http.ClientException {
      throw const SocietyAdminApiException(
        'Could not connect to the photo upload service.',
      );
    } on FileSystemException {
      throw const SocietyAdminApiException(
        'Could not read the selected photo. Please choose it again.',
      );
    }

    final uploaded = _decodeResponse(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw SocietyAdminApiException(
        _uploadErrorMessage(uploaded, response.statusCode),
      );
    }
    final photoUrl = _requireString(uploaded, 'secure_url', 'photo upload');
    if (Uri.tryParse(photoUrl)?.scheme != 'https') {
      throw const SocietyAdminApiException(
        'The upload service returned an invalid photo URL.',
      );
    }

    await _api.put('auth/profile/photo', {'photoUrl': photoUrl});
    return photoUrl;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _api.put('auth/change-password', {
      'oldPassword': currentPassword,
      'newPassword': newPassword,
    });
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
    throw FormatException('Invalid "$key" in $context.');
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      return _requireObject(decoded, 'photo upload');
    } on FormatException catch (error) {
      throw SocietyAdminApiException(
        'Invalid photo upload response: ${error.message}',
      );
    }
  }

  String _uploadErrorMessage(Map<String, dynamic> value, int statusCode) {
    final error = value['error'];
    if (error is Map<String, dynamic> &&
        error['message'] is String &&
        (error['message'] as String).isNotEmpty) {
      return error['message'] as String;
    }
    return 'Photo upload failed ($statusCode).';
  }

  String? _imageMimeType(String name) {
    final extension = name.split('.').last.toLowerCase();
    return switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'gif' => 'image/gif',
      'heic' || 'heif' => 'image/heic',
      'webp' => 'image/webp',
      _ => null,
    };
  }
}
