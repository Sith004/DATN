import 'dart:async';

import 'package:credit_risk_app/main.dart';
import 'package:credit_risk_app/models/customer_input.dart';
import 'package:credit_risk_app/models/prediction_history.dart';
import 'package:credit_risk_app/models/prediction_result.dart';
import 'package:credit_risk_app/screens/customer_input_form_screen.dart';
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

  testWidgets('Test 1: App renders Home Dashboard VCB-inspired smoke test with local AppRoboto font', (WidgetTester tester) async {
    await tester.pumpWidget(const CreditRiskMobileApp());
    await tester.pump();

    expect(AppTheme.lightTheme.textTheme.bodyMedium?.fontFamily, 'AppRoboto');
    expect(find.text('ĐÁNH GIÁ RỦI RO TÍN DỤNG'), findsOneWidget);
    expect(find.text('ỨNG DỤNG MACHINE LEARNING TRONG DỰ BÁO RỦI RO TÍN DỤNG'), findsOneWidget);
    expect(find.text('SV: Nguyễn Trọng Thể'), findsOneWidget);
    expect(find.text('MSSV: 1150080117'), findsOneWidget);
    expect(find.text('Đánh giá Rủi ro Khách hàng'), findsOneWidget);
    expect(find.text('Lịch sử Đánh giá Rủi ro'), findsOneWidget);
    expect(find.text('0.60 (Tối ưu)'), findsOneWidget);
    expect(find.text('0.5335'), findsOneWidget);
    expect(find.text('0.7769'), findsOneWidget);
    expect(find.text('0.5620'), findsOneWidget);
  });

  testWidgets('Test 2: Home Dashboard does NOT overflow on narrow screen (320x640)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      await tester.pumpWidget(const CreditRiskMobileApp());
      await tester.pump();
    } finally {
      FlutterError.onError = previousOnError;
    }

    expect(errors, isEmpty);
    expect(find.text('SV: Nguyễn Trọng Thể'), findsOneWidget);
    expect(find.text('MSSV: 1150080117'), findsOneWidget);
  });

  testWidgets('Test 3: CustomerInputFormScreen renders standardized labels, Quick Presets, and full AGE/EDUCATION/PAY texts', (WidgetTester tester) async {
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

    expect(find.text('HỒ SƠ KHÁCH HÀNG (23 BIẾN)'), findsOneWidget);
    expect(find.text('Dữ liệu mẫu thử nghiệm:'), findsOneWidget);
    expect(find.text('Mẫu rủi ro thấp'), findsOneWidget);
    expect(find.text('Mẫu khách hàng thông thường'), findsOneWidget);
    expect(find.text('Mẫu rủi ro cao'), findsOneWidget);
    expect(find.text('1. Thông tin khách hàng và hạn mức'), findsOneWidget);
    expect(find.text('2. Lịch sử trả nợ (6 tháng)'), findsOneWidget);
    expect(find.text('Độ tuổi (AGE) *'), findsOneWidget);
    expect(find.text('Từ 18 đến 100 tuổi'), findsOneWidget);
    expect(find.text('0: Trả tối thiểu'), findsNWidgets(6));
    expect(find.text('ĐÁNH GIÁ RỦI RO'), findsOneWidget);

    // Tap EDUCATION dropdown and verify full menu options are visible without overflow
    final eduDropdown = find.text('2 – Đại học');
    await tester.ensureVisible(eduDropdown);
    await tester.tap(eduDropdown);
    await tester.pumpAndSettle();

    expect(find.text('3 – Trung học phổ thông'), findsOneWidget);
    await tester.tap(find.text('3 – Trung học phổ thông').last);
    await tester.pumpAndSettle();

    // Closed field uses concise label '3 – THPT'
    expect(find.text('3 – THPT'), findsOneWidget);
  });

  testWidgets('Test 4: Quick Presets submit exact 23-variable JSON payloads and loading state has no overflow at 320px', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final capturedPayloads = <Map<String, dynamic>>[];
    Completer<PredictionResult>? pendingCompleter;

    Future<PredictionResult> fakePredict(CustomerInput input) {
      capturedPayloads.add(input.toJson());
      final completer = Completer<PredictionResult>();
      pendingCompleter = completer;
      return completer.future;
    }

    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = errors.add;

    try {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: CustomerInputFormScreen(predictHandler: fakePredict),
        ),
      );
      await tester.pump();

      final presetTests = <({String label, Map<String, dynamic> expectedJson, double prob, String predLabel, String risk})>[
        (
          label: 'Mẫu rủi ro thấp',
          expectedJson: CustomerInput.presetLowRisk().toJson(),
          prob: 0.0501,
          predLabel: 'Non-Default',
          risk: 'Low Risk',
        ),
        (
          label: 'Mẫu khách hàng thông thường',
          expectedJson: CustomerInput.presetNormal().toJson(),
          prob: 0.1394,
          predLabel: 'Non-Default',
          risk: 'Low Risk',
        ),
        (
          label: 'Mẫu rủi ro cao',
          expectedJson: CustomerInput.presetHighRisk().toJson(),
          prob: 0.7570,
          predLabel: 'Default',
          risk: 'High Risk',
        ),
      ];

      for (final tc in presetTests) {
        final presetBtn = find.text(tc.label);
        await tester.ensureVisible(presetBtn);
        await tester.tap(presetBtn);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        if (tc.label == 'Mẫu rủi ro cao') {
          expect(find.text('3 – THPT'), findsOneWidget);
        }

        final submitBtn = find.text('ĐÁNH GIÁ RỦI RO');
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitBtn);
        await tester.pump();

        // Loading state visible and overflow-free even on 320px width
        expect(find.text('Đang đánh giá rủi ro qua XGBoost Tuned...'), findsOneWidget);

        pendingCompleter!.complete(
          PredictionResult(
            predictionProbability: tc.prob,
            predictionLabel: tc.predLabel,
            riskLevel: tc.risk,
            threshold: 0.60,
            modelVersion: 'xgboost_tuned_v1',
            recordId: 77,
            persisted: true,
            persistenceMessage: 'Đã lưu',
            topRiskFactors: [
              RiskFactor(feature: 'MAX_PAY_DELAY', shapValue: 0.45, rawValue: 3.0, direction: '↑ Risk'),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('KẾT QUẢ ĐÁNH GIÁ RỦI RO TÍN DỤNG'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    } finally {
      FlutterError.onError = previousOnError;
    }

    expect(errors, isEmpty);
    expect(capturedPayloads.length, 3);
    expect(capturedPayloads[0], equals(CustomerInput.presetLowRisk().toJson()));
    expect(capturedPayloads[1], equals(CustomerInput.presetNormal().toJson()));
    expect(capturedPayloads[2], equals(CustomerInput.presetHighRisk().toJson()));
  });

  testWidgets('Test 5: PredictionResultScreen displays non-absolute classification, probability, and iconized SHAP factors', (WidgetTester tester) async {
    final mockResult = PredictionResult(
      predictionProbability: 0.7822,
      predictionLabel: 'Default',
      riskLevel: 'High Risk',
      threshold: 0.60,
      modelVersion: 'xgboost_tuned_v1',
      recordId: 101,
      persisted: true,
      persistenceMessage: 'Đã lưu thành công',
      topRiskFactors: [
        RiskFactor(feature: 'MAX_PAY_DELAY', shapValue: 0.48, rawValue: 3.0, direction: '↑ Risk'),
        RiskFactor(feature: 'PAY_0', shapValue: -0.22, rawValue: 0.0, direction: '↓ Risk'),
      ],
    );

    final mockInput = CustomerInput.presetHighRisk();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: PredictionResultScreen(result: mockResult, input: mockInput),
      ),
    );
    await tester.pump();

    expect(find.text('KẾT QUẢ ĐÁNH GIÁ RỦI RO TÍN DỤNG'), findsOneWidget);
    expect(find.text('DỰ BÁO: NGUY CƠ VỠ NỢ CAO (DEFAULT)'), findsOneWidget);
    expect(find.text('78.22%'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('MAX_PAY_DELAY'), findsOneWidget);
    expect(find.text('PAY_0'), findsOneWidget);
    expect(find.text('Tăng rủi ro'), findsOneWidget);
    expect(find.text('Giảm rủi ro'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_downward_rounded), findsOneWidget);
  });

  testWidgets('Test 6: SettingsScreen renders Base URL input, wraps long URL cleanly, and shows Preset buttons', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const SettingsScreen(),
      ),
    );
    await tester.pump();

    expect(find.text('CÀI ĐẶT HẠ TẦNG KẾT NỐI'), findsOneWidget);
    expect(find.text('Kiểm tra Kết nối Trực tiếp'), findsOneWidget);
    expect(find.text('LƯU VÀ ÁP DỤNG CẤU HÌNH'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'https://credit-risk-assessment-ml-fastapi-backend-production.example.com/api-gateway',
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Test 7: PredictionHistoryScreen handles empty, error, and 10-item pagination without overflow', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final requestedPages = <(int page, int pageSize)>[];

    Future<PredictionHistoryResponse> mockHistoryLoader({
      int page = 1,
      int pageSize = 10,
    }) async {
      requestedPages.add((page, pageSize));
      const total = 25;
      final startId = (page - 1) * pageSize + 1;
      final count = (startId + pageSize - 1 <= total) ? pageSize : (total - startId + 1);
      final items = List.generate(count, (i) {
        final id = startId + i;
        return PredictionHistoryItem(
          id: id,
          createdAt: '2026-11-30T09:00:00Z',
          limitBal: 200000,
          age: 30 + (id % 20),
          defaultProbability: id.isEven ? 0.72 : 0.15,
          predictionLabel: id.isEven ? 'Default' : 'Non-Default',
          riskLevel: id.isEven ? 'High Risk' : 'Low Risk',
          modelVersion: 'xgboost_tuned_v1',
        );
      });
      return PredictionHistoryResponse(
        items: items,
        total: total,
        page: page,
        pageSize: pageSize,
      );
    }

    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: PredictionHistoryScreen(historyLoader: mockHistoryLoader),
        ),
      );
      await tester.pumpAndSettle();

      expect(requestedPages, equals([(1, 10)]));
      expect(find.text('Cơ sở dữ liệu: 25 hồ sơ (1–10)'), findsOneWidget);
      expect(find.text('Trang 1/3'), findsOneWidget);
      expect(find.text('#1'), findsOneWidget);

      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();

      expect(requestedPages, equals([(1, 10), (2, 10)]));
      expect(find.text('Cơ sở dữ liệu: 25 hồ sơ (11–20)'), findsOneWidget);
      expect(find.text('Trang 2/3'), findsOneWidget);
      expect(find.text('#11'), findsOneWidget);

      // Empty state
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: PredictionHistoryScreen(
            key: const ValueKey('history_empty'),
            historyLoader: ({int page = 1, int pageSize = 10}) async =>
                PredictionHistoryResponse(items: [], total: 0, page: 1, pageSize: 10),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chưa có hồ sơ đánh giá nào'), findsOneWidget);

      // Error state
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: PredictionHistoryScreen(
            key: const ValueKey('history_error'),
            historyLoader: ({int page = 1, int pageSize = 10}) async {
              throw Exception('Timeout test');
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Không thể tải dữ liệu lịch sử'), findsOneWidget);
    } finally {
      FlutterError.onError = previousOnError;
    }

    expect(errors, isEmpty);
  });
}
