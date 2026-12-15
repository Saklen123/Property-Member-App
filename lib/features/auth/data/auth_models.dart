import 'package:equatable/equatable.dart';

enum AuthRoleFamily { admin, resident, security, enquiry, unsupported }

class AuthProfile extends Equatable {
  const AuthProfile({
    required this.key,
    required this.role,
    required this.label,
    required this.sublabel,
    this.orgId,
    this.societyId,
    this.unitId,
    this.gateId,
    this.hasSecurityAccess,
    this.hasAdminAccess,
  });

  final String key;
  final String role;
  final String label;
  final String sublabel;
  final String? orgId;
  final String? societyId;
  final String? unitId;
  final String? gateId;
  final bool? hasSecurityAccess;
  final bool? hasAdminAccess;

  AuthRoleFamily get family {
    if (role == 'RESIDENT') return AuthRoleFamily.resident;
    if (role == 'GUARD') return AuthRoleFamily.security;
    if (role == 'NEW_ENQUIRY') return AuthRoleFamily.enquiry;
    if (const {
      'PLATFORM_SUPER_ADMIN',
      'ORG_ADMIN',
      'HQ_ADMIN',
      'SOCIETY_ADMIN',
      'MODERATOR',
    }.contains(role)) {
      return AuthRoleFamily.admin;
    }
    return AuthRoleFamily.unsupported;
  }

  bool get isSelectable =>
      family == AuthRoleFamily.admin ||
      family == AuthRoleFamily.resident ||
      family == AuthRoleFamily.security ||
      family == AuthRoleFamily.enquiry;

  String get roleLabel => switch (role) {
        'PLATFORM_SUPER_ADMIN' => 'Platform Admin',
        'ORG_ADMIN' => 'Organization Admin',
        'HQ_ADMIN' => 'Headquarters Admin',
        'SOCIETY_ADMIN' => 'Society Admin',
        'MODERATOR' => 'Moderator',
        'RESIDENT' => 'Resident',
        'GUARD' => 'Security',
        'NEW_ENQUIRY' => 'New Enquiry',
        _ => role.replaceAll('_', ' '),
      };

  factory AuthProfile.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Profile must be an object.');
    }

    String requiredString(String key) {
      final result = value[key];
      if (result is! String || result.isEmpty) {
        throw FormatException('Profile is missing "$key".');
      }
      return result;
    }

    String? optionalString(String key) {
      final result = value[key];
      if (result == null || result is String) return result as String?;
      throw FormatException('Profile field "$key" must be a string or null.');
    }

    bool? optionalBool(String key) {
      final result = value[key];
      if (result == null || result is bool) return result as bool?;
      throw FormatException('Profile field "$key" must be a bool or null.');
    }

    return AuthProfile(
      key: requiredString('key'),
      role: requiredString('role'),
      label: requiredString('label'),
      sublabel: requiredString('sublabel'),
      orgId: optionalString('orgId'),
      societyId: optionalString('societyId'),
      unitId: optionalString('unitId'),
      gateId: optionalString('gateId'),
      hasSecurityAccess: optionalBool('hasSecurityAccess'),
      hasAdminAccess: optionalBool('hasAdminAccess'),
    );
  }

  Map<String, Object?> toJson() => {
        'key': key,
        'role': role,
        'label': label,
        'sublabel': sublabel,
        'orgId': orgId,
        'societyId': societyId,
        'unitId': unitId,
        'gateId': gateId,
        'hasSecurityAccess': hasSecurityAccess,
        'hasAdminAccess': hasAdminAccess,
      };

  @override
  List<Object?> get props => [
        key,
        role,
        label,
        sublabel,
        orgId,
        societyId,
        unitId,
        gateId,
        hasSecurityAccess,
        hasAdminAccess,
      ];
}

class LoginChallenge extends Equatable {
  const LoginChallenge({
    required this.preSessionToken,
    required this.profiles,
  });

  final String preSessionToken;
  final List<AuthProfile> profiles;

  factory LoginChallenge.fromJson(Map<String, dynamic> json) {
    final token = json['preSessionToken'];
    final profiles = json['profiles'];
    if (token is! String || token.isEmpty || profiles is! List) {
      throw const FormatException(
          'Login response is missing profiles or token.');
    }

    return LoginChallenge(
      preSessionToken: token,
      profiles: profiles
          .map(AuthProfile.fromJson)
          .where((profile) => profile.isSelectable)
          .toList(growable: false),
    );
  }

  @override
  List<Object?> get props => [preSessionToken, profiles];
}

class AuthSession extends Equatable {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.profile,
    required this.requiresPasswordChange,
  });

  final String accessToken;
  final String refreshToken;
  final AuthProfile profile;
  final bool requiresPasswordChange;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final accessToken = json['accessToken'];
    final refreshToken = json['refreshToken'];
    final rawProfile = json['profile'];
    final requiresPasswordChange = json['requiresPasswordChange'];
    if (accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty ||
        rawProfile == null ||
        (requiresPasswordChange != null && requiresPasswordChange is! bool)) {
      throw const FormatException('Session response is incomplete.');
    }

    return AuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      profile: AuthProfile.fromJson(rawProfile),
      requiresPasswordChange: requiresPasswordChange as bool? ?? false,
    );
  }

  Map<String, Object?> toJson() => {
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'profile': profile.toJson(),
        'requiresPasswordChange': requiresPasswordChange,
      };

  @override
  List<Object?> get props =>
      [accessToken, refreshToken, profile, requiresPasswordChange];
}

class AuthException implements Exception {
  const AuthException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
