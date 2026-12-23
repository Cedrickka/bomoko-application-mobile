class EnvironmentConfig {
  const EnvironmentConfig._();

  static const String productionApiBaseUrl =
      'https://api.bomokonamindule.com/api/';

  /// Autre adresse possible pour un essai :
  /// --dart-define=BOMOKO_API_BASE_URL=http://127.0.0.1:5195/api/
  static const String apiBaseUrl = String.fromEnvironment(
    'BOMOKO_API_BASE_URL',
    defaultValue: productionApiBaseUrl,
  );
}
