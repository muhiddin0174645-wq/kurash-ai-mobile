class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.example.com',
  );

  static const String apiKey = String.fromEnvironment(
    'API_KEY',
    defaultValue: '',
  );

  static const String appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.0.0',
  );

  static bool get isReleaseConfigured =>
      apiBaseUrl.startsWith('https://') &&
      apiBaseUrl != 'https://api.example.com' &&
      apiKey.isNotEmpty;
}
