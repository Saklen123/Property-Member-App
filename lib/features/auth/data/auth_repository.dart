class AuthRepository {
  /// Mock login. Replace with real API later.
  Future<bool> login({
    required String emailOrId,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 900));

    // Demo: demo@resident.com / 123456
    if (emailOrId.trim().toLowerCase() == 'demo@resident.com' &&
        password == '123456') {
      return true;
    }
    // Or any valid-looking input for testing
    if (emailOrId.trim().isNotEmpty && password.length >= 6) {
      return true;
    }
    return false;
  }
}
