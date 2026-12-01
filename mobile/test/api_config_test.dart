import 'package:credit_risk_app/config/api_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('ApiConfig falls back cleanly and normalizes trailing slashes', () async {
    const envUrl = String.fromEnvironment('API_BASE_URL', defaultValue: '');

    if (envUrl.isEmpty) {
      expect(ApiConfig.hasProductionEnvUrl, isFalse);
      expect(await ApiConfig.getBaseUrl(), ApiConfig.effectiveDefaultUrl);
    } else {
      expect(ApiConfig.hasProductionEnvUrl, isTrue);
      expect(await ApiConfig.getBaseUrl(), ApiConfig.envBaseUrl);

      // Simulate stale local SharedPreferences from earlier dev session
      SharedPreferences.setMockInitialValues({
        'api_base_url': 'http://127.0.0.1:8000',
      });
      expect(await ApiConfig.getBaseUrl(), ApiConfig.envBaseUrl);
    }

    await ApiConfig.setBaseUrl('http://192.168.100.12:8000///');
    expect(await ApiConfig.getBaseUrl(), 'http://192.168.100.12:8000');

    await ApiConfig.resetToDefault();
    expect(await ApiConfig.getBaseUrl(), ApiConfig.effectiveDefaultUrl);
  });
}

