import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import 'pet_models.dart';

class PetUploadFile {
  const PetUploadFile({
    required this.name,
    required this.length,
    required this.openRead,
  });

  factory PetUploadFile.fromPlatformFile(PlatformFile file) => PetUploadFile(
        name: file.name,
        length: file.length,
        openRead: () => file.xFile.openRead(),
      );

  final String name;
  final Future<int?> Function() length;
  final Stream<List<int>> Function() openRead;
}

class PetFormInput {
  const PetFormInput({
    required this.name,
    required this.species,
    required this.breed,
    required this.color,
    required this.gender,
    required this.dob,
    required this.vaccinated,
    required this.info,
    this.photo,
    this.vaccinationCertificate,
    this.adoptionCertificate,
    this.neuterCertificate,
  });

  final String name;
  final String species;
  final String breed;
  final String color;
  final String? gender;
  final String? dob;
  final bool vaccinated;
  final String info;
  final PetUploadFile? photo;
  final PetUploadFile? vaccinationCertificate;
  final PetUploadFile? adoptionCertificate;
  final PetUploadFile? neuterCertificate;
}

class PetManagementException implements Exception {
  const PetManagementException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PetRepository {
  PetRepository({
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

  Future<ResidentUnitPets> loadMyPets() async {
    final session = await _readResidentSession();
    final response = await _request(
      'GET',
      'me/unit-details',
      accessToken: session.accessToken,
    );
    try {
      return ResidentUnitPets.fromJson(response);
    } on FormatException catch (error) {
      throw PetManagementException(
        'Invalid resident pet response: ${error.message}',
      );
    }
  }

  Future<ResidentPetAgreementStatus> loadPetAgreementStatus({
    required String unitId,
  }) async {
    final session = await _readResidentSession();
    final query = Uri(queryParameters: {'unitId': unitId}).query;
    final response = await _request(
      'GET',
      'pet-agreement/status?$query',
      accessToken: session.accessToken,
    );
    try {
      return ResidentPetAgreementStatus.fromJson(response, unitId: unitId);
    } on FormatException catch (error) {
      throw PetManagementException(
        'Invalid pet agreement status response: ${error.message}',
      );
    }
  }

  Future<String> acceptPetAgreement({
    required String unitId,
    required String agreementVersion,
    required String agreementVersionId,
  }) async {
    final session = await _readResidentSession();
    final response = await _request(
      'POST',
      'pet-agreement/accept',
      accessToken: session.accessToken,
      body: {
        'acknowledged': true,
        'agreementVersion': agreementVersion,
        'agreementVersionId': agreementVersionId,
        'unitId': unitId,
      },
    );
    try {
      final acceptance = _requireObject(response, 'pet agreement acceptance');
      final acceptedAt = acceptance['acceptedAt'];
      if (acceptedAt is String && DateTime.tryParse(acceptedAt) != null) {
        return acceptedAt;
      }
      throw const FormatException(
        'Invalid "acceptedAt" in pet agreement acceptance; expected a string.',
      );
    } on FormatException catch (error) {
      throw PetManagementException(
        'Invalid pet agreement acceptance response: ${error.message}',
      );
    }
  }

  Future<ResidentPet> createPet({
    required String unitId,
    required PetFormInput input,
  }) async {
    final session = await _readResidentSession();
    final uploaded = await _uploadAssets(input, session.accessToken);
    final response = await _request(
      'POST',
      'pets',
      accessToken: session.accessToken,
      body: _petBody(input, unitId: unitId, uploaded: uploaded),
    );
    return _parsePetResponse(response, 'create');
  }

  Future<ResidentPet> updatePet({
    required ResidentPet existingPet,
    required PetFormInput input,
  }) async {
    final session = await _readResidentSession();
    final uploaded = await _uploadAssets(input, session.accessToken);
    final response = await _request(
      'PATCH',
      'pets/${Uri.encodeComponent(existingPet.id)}',
      accessToken: session.accessToken,
      body: _petBody(
        input,
        existingPet: existingPet,
        uploaded: uploaded,
      ),
    );
    return _parsePetResponse(response, 'update');
  }

  ResidentPet _parsePetResponse(Object? response, String action) {
    try {
      return ResidentPet.fromJson(response);
    } on FormatException catch (error) {
      throw PetManagementException(
        'Invalid pet $action response: ${error.message}',
      );
    }
  }

  Map<String, Object?> _petBody(
    PetFormInput input, {
    String? unitId,
    ResidentPet? existingPet,
    required Map<String, _PetUpload> uploaded,
  }) {
    _PetUpload? currentOrUploaded(String key, _PetUpload? current) =>
        uploaded[key] ?? current;

    final photo = currentOrUploaded(
      'photo',
      existingPet == null
          ? null
          : _PetUpload(
              url: existingPet.photoUrl,
              publicId: existingPet.photoPublicId,
            ),
    );
    final vaccination = currentOrUploaded(
      'vaccination',
      existingPet == null
          ? null
          : _PetUpload(
              url: existingPet.vaccinationCertUrl,
              publicId: existingPet.vaccinationCertPublicId,
            ),
    );
    final adoption = currentOrUploaded(
      'adoption',
      existingPet == null
          ? null
          : _PetUpload(
              url: existingPet.adoptionCertUrl,
              publicId: existingPet.adoptionCertPublicId,
            ),
    );
    final neuter = currentOrUploaded(
      'neuter',
      existingPet == null
          ? null
          : _PetUpload(
              url: existingPet.neuterCertUrl,
              publicId: existingPet.neuterCertPublicId,
            ),
    );

    return {
      if (unitId != null) 'unitId': unitId,
      'name': input.name.trim(),
      'species': _nullableTrim(input.species),
      'breed': input.breed.trim(),
      'color': _nullableTrim(input.color),
      'gender': input.gender,
      'dob': input.dob,
      'vaccinated': input.vaccinated,
      'info': _nullableTrim(input.info),
      'photoUrl': photo?.url,
      'photoPublicId': photo?.publicId,
      'vaccinationCertUrl': vaccination?.url,
      'vaccinationCertPublicId': vaccination?.publicId,
      'adoptionCertUrl': adoption?.url,
      'adoptionCertPublicId': adoption?.publicId,
      'neuterCertUrl': neuter?.url,
      'neuterCertPublicId': neuter?.publicId,
    };
  }

  String? _nullableTrim(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<Map<String, _PetUpload>> _uploadAssets(
    PetFormInput input,
    String accessToken,
  ) async {
    final uploads = <String, Future<_PetUpload?>>{
      if (input.photo != null)
        'photo': _uploadFile(
          input.photo!,
          'haventria/pets/photo',
          accessToken,
          imagesOnly: true,
        ),
      if (input.vaccinationCertificate != null)
        'vaccination': _uploadFile(
          input.vaccinationCertificate!,
          'haventria/pets/vaccination',
          accessToken,
        ),
      if (input.adoptionCertificate != null)
        'adoption': _uploadFile(
          input.adoptionCertificate!,
          'haventria/pets/adoption',
          accessToken,
        ),
      if (input.neuterCertificate != null)
        'neuter': _uploadFile(
          input.neuterCertificate!,
          'haventria/pets/neuter',
          accessToken,
        ),
    };

    final keys = uploads.keys.toList(growable: false);
    final files = await Future.wait(uploads.values);
    return {
      for (var index = 0; index < keys.length; index++)
        if (files[index] != null) keys[index]: files[index]!,
    };
  }

  Future<_PetUpload?> _uploadFile(
    PetUploadFile file,
    String folder,
    String accessToken, {
    bool imagesOnly = false,
  }) async {
    try {
      final mimeType = _mimeType(file.name);
      if (imagesOnly && !mimeType.startsWith('image/')) {
        throw const PetManagementException(
          'Pet photos must be an image file.',
        );
      }
      if (!imagesOnly &&
          !mimeType.startsWith('image/') &&
          mimeType != 'application/pdf') {
        throw PetManagementException(
          'Unsupported document type for "${file.name}". Choose an image or PDF.',
        );
      }

      final fileSize = await file.length();
      if (fileSize == null) {
        throw const PetManagementException(
          'The selected file could not be opened. Please choose it again.',
        );
      }

      final signUri = ApiConfig.endpoint(
        'uploads/sign',
        baseUrl: _baseUrl,
      ).replace(queryParameters: {'folder': folder});
      final signatureResponse = await _sendRequest(
        http.Request('POST', signUri)..headers.addAll(_headers(accessToken)),
        failureMessage: 'Could not authorize pet document upload.',
      );
      final signature = _requireObject(
        signatureResponse,
        'Cloudinary upload signature',
      );
      final cloudName =
          _requireString(signature, 'cloudName', 'upload signature');
      final apiKey = _requireString(signature, 'apiKey', 'upload signature');
      final timestamp = signature['timestamp'];
      if (timestamp is! num) {
        throw const PetManagementException(
          'The server returned an invalid upload signature.',
        );
      }
      final uploadSignature =
          _requireString(signature, 'signature', 'upload signature');
      final signedFolder =
          _requireString(signature, 'folder', 'upload signature');
      final resourceType = mimeType.startsWith('image/') ? 'image' : 'raw';
      final uploadRequest = http.MultipartRequest(
        'POST',
        Uri.https(
          'api.cloudinary.com',
          '/v1_1/$cloudName/$resourceType/upload',
        ),
      )
        ..fields.addAll({
          'api_key': apiKey,
          'timestamp': timestamp.toString(),
          'signature': uploadSignature,
          'folder': signedFolder,
        })
        ..files.add(
          http.MultipartFile(
            'file',
            file.openRead(),
            fileSize,
            filename: file.name,
          ),
        );
      final uploadResponse = await _sendRequest(
        uploadRequest,
        failureMessage: 'Could not upload "${file.name}".',
      );
      final result = _requireObject(uploadResponse, 'Cloudinary response');
      return _PetUpload(
        url: _requireString(result, 'secure_url', 'Cloudinary response'),
        publicId: _requireString(result, 'public_id', 'Cloudinary response'),
      );
    } on FileSystemException {
      throw const PetManagementException(
        'Could not read the selected file. Please choose it again.',
      );
    } on FormatException catch (error) {
      throw PetManagementException(
        'Invalid file upload response: ${error.message}',
      );
    }
  }

  Future<Object?> _request(
    String method,
    String path, {
    required String accessToken,
    Map<String, Object?>? body,
  }) {
    final request = http.Request(
      method,
      ApiConfig.endpoint(path, baseUrl: _baseUrl),
    )..headers.addAll(_headers(accessToken));
    if (body != null) {
      request
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode(body);
    }
    return _sendRequest(
      request,
      failureMessage: 'Could not save pet details.',
    );
  }

  Future<Object?> _sendRequest(
    http.BaseRequest request, {
    required String failureMessage,
  }) async {
    late final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 45)),
      );
    } on TimeoutException {
      throw const PetManagementException(
        'The request timed out. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const PetManagementException(
        'Could not connect. Check your connection and try again.',
      );
    }

    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw const PetManagementException(
            'The server returned an invalid response.',
          );
        }
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PetManagementException(
        _errorMessage(decoded, response.statusCode, failureMessage),
      );
    }
    return decoded;
  }

  Future<AuthSession> _readResidentSession() async {
    try {
      final session = await _sessionStore.read();
      if (session == null) {
        throw const PetManagementException(
          'Your session has expired. Please sign in again.',
        );
      }
      if (session.profile.family != AuthRoleFamily.resident) {
        throw const PetManagementException(
          'Manage Pets is available to resident accounts only.',
        );
      }
      return session;
    } on AuthException catch (error) {
      throw PetManagementException(error.message);
    }
  }

  Map<String, String> _headers(String accessToken) => {
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      };

  String _errorMessage(
    Object? response,
    int statusCode,
    String fallback,
  ) {
    if (response is Map<String, dynamic>) {
      final message = response['message'];
      if (message is String && message.isNotEmpty) return message;
      if (message is List) {
        final messages = message.whereType<String>().toList();
        if (messages.isNotEmpty) return messages.join(', ');
      }
    }
    return '$fallback ($statusCode)';
  }
}

class _PetUpload {
  const _PetUpload({required this.url, required this.publicId});

  final String? url;
  final String? publicId;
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

String _mimeType(String fileName) {
  final extension = fileName.toLowerCase().split('.').last;
  return switch (extension) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    'pdf' => 'application/pdf',
    _ => 'application/octet-stream',
  };
}
