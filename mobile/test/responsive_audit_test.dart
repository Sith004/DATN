import 'package:credit_risk_app/models/customer_input.dart';
import 'package:credit_risk_app/models/prediction_history.dart';
import 'package:credit_risk_app/models/prediction_result.dart';
import 'package:credit_risk_app/screens/customer_input_form_screen.dart';
import 'package:credit_risk_app/screens/home_dashboard_screen.dart';
import 'package:credit_risk_app/screens/prediction_history_screen.dart';
import 'package:credit_risk_app/screens/prediction_result_screen.dart';
import 'package:credit_risk_app/screens/settings_screen.dart';
import 'package:credit_risk_app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const viewports = <({String name, double width, double height})>[
    (name: 'Android_320_portrait', width: 320, height: 640),
    (name: 'Android_360_portrait', width: 360, height: 800),
    (name: 'Android_393_portrait', width: 393, height: 851),
    (name: 'Android_412_portrait', width: 412, height: 915),
    (name: 'Android_430_portrait', width: 430, height: 932),
    (name: 'Android_landscape_640', width: 640, height: 360),
    (name: 'Tablet_768_portrait', width: 768, height: 1024),
    (name: 'Tablet_1024_landscape', width: 1024, height: 768),
    (name: 'Laptop_1280', width: 1280, height: 800),
    (name: 'Desktop_1440', width: 1440, height: 900),
    (name: 'Desktop_1920', width: 1920, height: 1080),
  ];

  const textScales = <double>[1.0, 1.15, 1.30, 1.50];

  final sampleResult = PredictionResult(
    predictionProbability: 0.7570,
    predictionLabel: 'Default',
    riskLevel: 'High Risk',
    threshold: 0.60,
    modelVersion: 'xgboost_tuned_v1',
    recordId: 42,
    persisted: false,
    persistenceMessage: 'Chưa kết nối CSDL PostgreSQL (Hoạt động ở chế độ Graceful)',
    topRiskFactors: [
      RiskFactor(feature: 'MAX_PAY_DELAY', shapValue: 0.4494, rawValue: 3.0, direction: '↑ Risk'),
      RiskFactor(feature: 'PAY_0', shapValue: 0.2797, rawValue: 3.0, direction: '↑ Risk'),
      RiskFactor(feature: 'UTILIZATION_RATE_SEPT', shapValue: 0.0942, rawValue: 0.96, direction: '↑ Risk'),
      RiskFactor(feature: 'LIMIT_BAL', shapValue: -0.0810, rawValue: 50000.0, direction: '↓ Risk'),
      RiskFactor(feature: 'MEAN_PAY_AMT', shapValue: -0.0450, rawValue: 83.3, direction: '↓ Risk'),
    ],
  );

  Future<PredictionHistoryResponse> sampleHistoryLoader({int page = 1, int pageSize = 10}) async {
    return PredictionHistoryResponse(
      items: List.generate(
        5,
        (i) => PredictionHistoryItem(
          id: i + 1,
          createdAt: '2026-12-01T09:00:00Z',
          limitBal: 200000,
          age: 35,
          defaultProbability: i == 0 ? 0.7570 : 0.1394,
          predictionLabel: i == 0 ? 'Default' : 'Non-Default',
          riskLevel: i == 0 ? 'High Risk' : 'Low Risk',
          modelVersion: 'xgboost_tuned_v1',
        ),
      ),
      total: 15,
      page: page,
      pageSize: pageSize,
    );
  }

  Future<void> pumpAndAssertNoOverflow(
    WidgetTester tester,
    Widget screen, {
    required double width,
    required double height,
    required double textScale,
    required String label,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;

    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = errors.add;

    try {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: child!,
          ),
          home: screen,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    } finally {
      FlutterError.onError = previousOnError;
    }

    expect(
      errors,
      isEmpty,
      reason: 'Layout/overflow error on $label @ ${width.toInt()}x${height.toInt()} scale $textScale: '
          '${errors.map((e) => e.exceptionAsString()).join(" | ")}',
    );
  }

  testWidgets('Responsive matrix: all 5 screens pass 11 viewports x 4 text scales without overflow', (WidgetTester tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final vp in viewports) {
      for (final scale in textScales) {
        await pumpAndAssertNoOverflow(
          tester,
          const HomeDashboardScreen(),
          width: vp.width,
          height: vp.height,
          textScale: scale,
          label: 'Home_${vp.name}',
        );
        await pumpAndAssertNoOverflow(
          tester,
          const CustomerInputFormScreen(),
          width: vp.width,
          height: vp.height,
          textScale: scale,
          label: 'InputForm_${vp.name}',
        );
        await pumpAndAssertNoOverflow(
          tester,
          PredictionResultScreen(result: sampleResult, input: CustomerInput.presetHighRisk()),
          width: vp.width,
          height: vp.height,
          textScale: scale,
          label: 'Result_${vp.name}',
        );
        await pumpAndAssertNoOverflow(
          tester,
          PredictionHistoryScreen(historyLoader: sampleHistoryLoader),
          width: vp.width,
          height: vp.height,
          textScale: scale,
          label: 'History_${vp.name}',
        );
        await pumpAndAssertNoOverflow(
          tester,
          const SettingsScreen(),
          width: vp.width,
          height: vp.height,
          textScale: scale,
          label: 'Settings_${vp.name}',
        );
      }
    }
  });

  testWidgets('CustomerInputFormScreen validates AGE bounds 18..100 without altering validation rules', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const CustomerInputFormScreen(),
      ),
    );
    await tester.pump();

    final ageFinder = find.widgetWithText(TextFormField, 'Độ tuổi (AGE) *');
    expect(ageFinder, findsOneWidget);

    await tester.enterText(ageFinder, '17');
    final submitBtn = find.text('ĐÁNH GIÁ RỦI RO');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();

    expect(find.text('Độ tuổi hợp lệ từ 18 đến 100'), findsOneWidget);

    await tester.enterText(ageFinder, '101');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();

    expect(find.text('Độ tuổi hợp lệ từ 18 đến 100'), findsOneWidget);
  });
}

