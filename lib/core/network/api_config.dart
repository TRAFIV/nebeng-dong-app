abstract final class ApiConfig {
  static const baseUrl = String.fromEnvironment('API_BASE_URL');

  static bool get isConfigured => baseUrl.isNotEmpty;

  static Uri? get privacyPolicy =>
      isConfigured ? Uri.parse(baseUrl).resolve('/privasi') : null;

  static const timeout = Duration(seconds: 15);
}
