import '../../../auth/data/auth_models.dart';
import '../../../auth/data/auth_session_store.dart';
import '../../data/society_admin_api.dart';

class SocietyAdminProjectOptions {
  const SocietyAdminProjectOptions({
    required this.activeProfile,
    required this.profiles,
  });

  final AuthProfile activeProfile;
  final List<AuthProfile> profiles;
}

class SocietyAdminProjectRepository {
  factory SocietyAdminProjectRepository({
    SocietyAdminApi? api,
    AuthSessionStore? sessionStore,
  }) {
    final store = sessionStore ?? SecureAuthSessionStore();
    return SocietyAdminProjectRepository._(
      api ?? SocietyAdminApi(sessionStore: store),
      store,
    );
  }

  SocietyAdminProjectRepository._(this._api, this._sessionStore);

  final SocietyAdminApi _api;
  final AuthSessionStore _sessionStore;

  Future<SocietyAdminProjectOptions> loadProjects() async {
    final response = await _api.get('auth/profiles');
    if (response is! List) {
      throw const SocietyAdminApiException(
        'The server returned an invalid project list.',
      );
    }

    final profiles = <AuthProfile>[];
    for (var index = 0; index < response.length; index++) {
      try {
        final profile = AuthProfile.fromJson(response[index]);
        if (profile.role == 'SOCIETY_ADMIN') profiles.add(profile);
      } on FormatException catch (error) {
        throw SocietyAdminApiException(
          'Invalid project profile at item ${index + 1}: ${error.message}',
        );
      }
    }

    final AuthSession? session;
    try {
      session = await _sessionStore.read();
    } on AuthException catch (error) {
      throw SocietyAdminApiException(error.message);
    }

    if (session == null || session.profile.role != 'SOCIETY_ADMIN') {
      throw const SocietyAdminApiException(
        'Project switching is available to Society Admin accounts only.',
      );
    }

    return SocietyAdminProjectOptions(
      activeProfile: session.profile,
      profiles: List.unmodifiable(profiles),
    );
  }

  Future<AuthSession> switchProject(AuthProfile profile) async {
    if (profile.role != 'SOCIETY_ADMIN') {
      throw const SocietyAdminApiException(
        'Only Society Admin projects can be selected here.',
      );
    }

    final response = await _api.post(
      'auth/switch-profile',
      {'profileKey': profile.key},
    );
    late final AuthSession session;
    try {
      if (response is! Map<String, dynamic>) {
        throw const FormatException('Expected an object.');
      }
      session = AuthSession.fromJson(response);
    } on FormatException catch (error) {
      throw SocietyAdminApiException(
        'The server returned an invalid project session: ${error.message}',
      );
    }

    if (session.profile.key != profile.key ||
        session.profile.role != 'SOCIETY_ADMIN') {
      throw const SocietyAdminApiException(
        'The server returned a different project profile.',
      );
    }

    try {
      await _sessionStore.save(session);
    } on AuthException catch (error) {
      throw SocietyAdminApiException(error.message);
    }
    return session;
  }

  void close() => _api.close();
}
