enum AppEnv { dev, staging, prod }

/// Environment config. Pass with:
/// flutter run --dart-define=ENV=prod --dart-define=API_BASE_URL=https://...
class AppConfig {
  const AppConfig._();

  static const String _env = String.fromEnvironment(
    'ENV',
    defaultValue: 'prod',
  );
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://stokogenrestuapi.mrshakil.com',
  );

  static AppEnv get env => AppEnv.values.firstWhere(
    (e) => e.name == _env,
    orElse: () => AppEnv.prod,
  );
  static bool get isProd => env == AppEnv.prod;

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);
}
