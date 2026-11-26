class Validators {
  Validators._();

  static String? validateEmailOrId(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email or Member ID is required';
    }
    final input = value.trim();
    final emailRegex = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[\w\-]{2,4}$');
    final idRegex = RegExp(r'^[A-Za-z0-9\-_]{3,}$');
    if (!emailRegex.hasMatch(input) && !idRegex.hasMatch(input)) {
      return 'Enter a valid email or member ID';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'Password must be at least 6 characters';
    return null;
  }
}