import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiConfig {
  static const String _keyBaseUrl = 'api_base_url';
  static const String _keyEnvAtOverride = 'api_base_url_env';

  // Production FastAPI URL injected at build time via:
  // --dart-define=API_BASE_URL=https://<your-fastapi-domain>
  static const String _envApiBaseUrlRaw = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  // Default server address: Windows Host IP on Wi-Fi for physical phones (Local Mode)
  static const String defaultBaseUrl = 'http://192.168.100.11:8000';

  // Common alternate presets
  static const String emulatorBaseUrl = 'http://10.0.2.2:8000';
  static const String localhostBaseUrl = 'http://127.0.0.1:8000';

  static String _normalizeUrl(String url) {
    String normalized = url.trim();
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  static String get envBaseUrl => _normalizeUrl(_envApiBaseUrlRaw);

  static bool get hasProductionEnvUrl => envBaseUrl.isNotEmpty;

  static bool _isLocalOrPrivateUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('127.0.0.1') ||
        lower.contains('localhost') ||
        lower.contains('10.0.2.2') ||
        lower.contains('192.168.');
  }

  static String get effectiveDefaultUrl {
    if (hasProductionEnvUrl) {
      return envBaseUrl;
    }
    return kIsWeb ? localhostBaseUrl : defaultBaseUrl;
  }

  static Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_keyBaseUrl);
    if (saved == null || saved.trim().isEmpty) {
      return effectiveDefaultUrl;
    }

    final normalizedSaved = _normalizeUrl(saved);
    if (hasProductionEnvUrl && _isLocalOrPrivateUrl(normalizedSaved)) {
      final overrideEnv = _normalizeUrl(prefs.getString(_keyEnvAtOverride) ?? '');
      if (overrideEnv != envBaseUrl) {
        return envBaseUrl;
      }
    }
    return normalizedSaved;
  }

  static Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final normalized = _normalizeUrl(url);
    if (normalized.isEmpty) {
      await resetToDefault();
      return;
    }
    await prefs.setString(_keyBaseUrl, normalized);
    await prefs.setString(_keyEnvAtOverride, envBaseUrl);
  }

  static Future<void> resetToDefault() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyBaseUrl);
    await prefs.remove(_keyEnvAtOverride);
  }
}
