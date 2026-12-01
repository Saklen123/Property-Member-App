class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.jinanamproperty.com/api',
  );

  static Uri endpoint(String path, {Uri? baseUrl}) {
    final root = (baseUrl?.toString() ?? ApiConfig.baseUrl)
        .replaceFirst(RegExp(r'/+$'), '');
    return Uri.parse('$root/${path.replaceFirst(RegExp(r'^/+'), '')}');
  }
}
