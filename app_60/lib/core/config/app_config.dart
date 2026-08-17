class AppConfig {
  AppConfig._();

  /// Web App URL. Prefer build-time `--dart-define=APPS_SCRIPT_URL=...`;
  /// default keeps local debug rebuilds usable when the flag is omitted.
  static const String appsScriptUrl = String.fromEnvironment(
    'APPS_SCRIPT_URL',
    defaultValue:
        'https://script.google.com/macros/s/AKfycbz9ci8uxhIqsiHGTw4wUPlwhOANDeQufcVn-owieUBYCE-7LQuLRNQIbh1jq6HIRkwtuA/exec',
  );
  static const Duration offlineSessionValidity = Duration(days: 7);
  static const String installIdKey = 'lukice_install_id';

  static bool get isApiConfigured => appsScriptUrl.trim().isNotEmpty;
}
