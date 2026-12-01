import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/customer_input.dart';
import '../models/prediction_result.dart';
import '../theme/app_theme.dart';
import '../widgets/banking_components.dart';
import 'prediction_history_screen.dart';

class PredictionResultScreen extends StatelessWidget {
  final PredictionResult result;
  final CustomerInput input;

  const PredictionResultScreen({
    super.key,
    required this.result,
    required this.input,
  });

  @override
  Widget build(BuildContext context) {
    final double probPercent = result.predictionProbability * 100;
    final double thresholdPercent = result.threshold * 100;
    final bool isDefault = result.isDefault;

    Color riskColor;
    Color riskBgColor;
    IconData riskIcon;
    String headlineText;

    if (result.riskLevel == 'High Risk' || isDefault) {
      riskColor = AppTheme.riskHigh;
      riskBgColor = AppTheme.riskHighBg;
      riskIcon = Icons.warning_amber_rounded;
      headlineText = 'DỰ BÁO: NGUY CƠ VỠ NỢ CAO (DEFAULT)';
    } else if (result.riskLevel == 'Medium Risk') {
      riskColor = AppTheme.riskMedium;
      riskBgColor = AppTheme.riskMediumBg;
      riskIcon = Icons.info_outline;
      headlineText = 'DỰ BÁO: RỦI RO TRUNG BÌNH (NON-DEFAULT)';
    } else {
      riskColor = AppTheme.riskLow;
      riskBgColor = AppTheme.riskLowBg;
      riskIcon = Icons.verified_user_outlined;
      headlineText = 'DỰ BÁO: NGUY CƠ RỦI RO THẤP (NON-DEFAULT)';
    }

    final double maxAbsShap = result.topRiskFactors.isEmpty
        ? 1.0
        : result.topRiskFactors
            .map((e) => e.shapValue.abs())
            .reduce(math.max)
            .clamp(1e-6, double.infinity);

    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('KẾT QUẢ ĐÁNH GIÁ RỦI RO TÍN DỤNG'),
        ),
      ),
      body: SingleChildScrollView(
        child: SafeArea(
          top: false,
          child: ResponsivePageContainer(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Thông báo trạng thái Lưu trữ PostgreSQL
                _buildPersistenceBanner(context),

                const SizedBox(height: 14),

                // 2. Thẻ Đánh giá Rủi ro Tổng thể phong cách Báo cáo Tài chính
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: riskBgColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: riskColor.withValues(alpha: 0.3), width: 2),
                          ),
                          child: Icon(riskIcon, color: riskColor, size: 48),
                        ),
                        const SizedBox(height: 14),

                        Text(
                          headlineText,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: riskColor,
                            letterSpacing: 0.3,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),

                        RiskBadge(
                          riskLevel: result.riskLevel,
                          isDefault: isDefault,
                          probability: result.predictionProbability,
                        ),

                        const SizedBox(height: 20),
                        const Divider(height: 1),
                        const SizedBox(height: 16),

                        // Hai cột chỉ số: Xác suất vs Ngưỡng quyết định
                        IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildMetricColumn(
                                  'Xác suất Vỡ nợ (PD)',
                                  '${probPercent.toStringAsFixed(2)}%',
                                  riskColor,
                                  'Mô hình XGBoost',
                                ),
                              ),
                              Container(width: 1, color: AppTheme.cardBorder),
                              Expanded(
                                child: _buildMetricColumn(
                                  'Ngưỡng Quyết định',
                                  '${thresholdPercent.toStringAsFixed(0)}%',
                                  AppTheme.headingNavy,
                                  'Threshold tối ưu W8',
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Thước đo xác suất trực quan (Probability Progress Bar)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              alignment: WrapAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Thước đo Rủi ro (0% - 100%)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.bodyText,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  isDefault
                                      ? 'Vượt ngưỡng +${(probPercent - thresholdPercent).toStringAsFixed(1)}%'
                                      : 'Dưới ngưỡng phân loại ${thresholdPercent.toStringAsFixed(0)}%',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: riskColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: result.predictionProbability.clamp(0.0, 1.0),
                                minHeight: 10,
                                backgroundColor: AppTheme.backgroundLight,
                                valueColor: AlwaysStoppedAnimation<Color>(riskColor),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // 3. Ý nghĩa Nghiệp vụ & Khuyến nghị Tham khảo (Không khẳng định tuyệt đối)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.lightbulb_outline, color: AppTheme.primaryGreen, size: 20),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Khuyến nghị Hỗ trợ Quyết định (DSS)',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.headingNavy,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _buildAdvisoryText(probPercent, thresholdPercent, isDefault),
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: AppTheme.headingNavy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // 4. Giải thích Minh bạch với SHAP (Explainable AI)
                if (result.topRiskFactors.isNotEmpty) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.psychology_outlined, color: AppTheme.primaryGreen, size: 20),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Giải thích SHAP (Top Yếu tố Ảnh hưởng)',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.headingNavy,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Phân tích đóng góp cục bộ (Local Explanation) qua TreeExplainer',
                            style: TextStyle(fontSize: 12, color: AppTheme.bodyText),
                          ),
                          const SizedBox(height: 12),
                          for (int idx = 0; idx < result.topRiskFactors.length; idx++) ...[
                            _buildShapFactorRow(
                              result.topRiskFactors[idx],
                              maxAbsShap,
                            ),
                            if (idx < result.topRiskFactors.length - 1)
                              const Divider(height: 14, color: AppTheme.dividerColor),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // 5. Nút điều hướng Hành động (Responsive chống tràn trên 320px @ 150%)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                    final historyBtn = OutlinedButton.icon(
                      icon: const Icon(Icons.history_edu, size: 18),
                      label: const Text('Xem Lịch sử', maxLines: 1, overflow: TextOverflow.ellipsis),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PredictionHistoryScreen(),
                          ),
                        );
                      },
                    );
                    final newBtn = ElevatedButton.icon(
                      icon: const Icon(Icons.replay, size: 18),
                      label: const Text('Hồ sơ Mới', maxLines: 1, overflow: TextOverflow.ellipsis),
                      onPressed: () => Navigator.pop(context),
                    );

                    if (constraints.maxWidth < 340 || textScale > 1.25) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          historyBtn,
                          const SizedBox(height: 10),
                          newBtn,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: historyBtn),
                        const SizedBox(width: 12),
                        Expanded(child: newBtn),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 18),

                // 6. Educational Disclaimer
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceWhite,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, size: 16, color: AppTheme.bodyText),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tuyên bố học thuật: Kết quả dự báo là sản phẩm thực nghiệm của mô hình Machine Learning phục vụ Đồ án Tốt nghiệp tại HCMUNRE, đóng vai trò công cụ hỗ trợ ra quyết định (DSS) và không khẳng định tuyệt đối khả năng trả nợ của khách hàng.',
                          style: TextStyle(fontSize: 11.5, color: AppTheme.bodyText, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _buildAdvisoryText(double probPercent, double thresholdPercent, bool isDefault) {
    final probStr = probPercent.toStringAsFixed(1);
    final threshStr = thresholdPercent.toStringAsFixed(1);
    if (isDefault) {
      return 'Mô hình XGBoost Tuned ước tính xác suất vỡ nợ ở mức $probStr%, cao hơn ngưỡng phân loại $threshStr%. '
          'Hồ sơ được xếp vào nhóm cần thẩm định chặt chẽ; khuyến nghị xem xét các yếu tố rủi ro SHAP bên dưới, cân nhắc giới hạn hạn mức hoặc yêu cầu bổ sung tài sản bảo đảm trước khi ra quyết định.';
    }
    if (result.riskLevel == 'Medium Risk') {
      return 'Mô hình ước tính xác suất vỡ nợ ở mức trung bình ($probStr%, thấp hơn ngưỡng phân loại $threshStr%). '
          'Khuyến nghị kiểm tra bổ sung lịch sử thanh toán 3 kỳ gần nhất và tỷ lệ sử dụng hạn mức trước khi quyết định phê duyệt.';
    }
    return 'Mô hình ước tính xác suất rủi ro vỡ nợ ở mức thấp ($probStr%, dưới ngưỡng phân loại $threshStr%). '
        'Kết quả cho thấy hồ sơ hiện tại có mức độ rủi ro ước tính thấp theo dữ liệu đầu vào; việc phê duyệt vẫn cần đối chiếu thêm chính sách tín dụng và thẩm định thực tế.';
  }

  Widget _buildShapFactorRow(RiskFactor factor, double maxAbsShap) {
    final bool increasesRisk = factor.shapValue > 0;
    final Color chipColor = increasesRisk ? AppTheme.riskHigh : AppTheme.riskLow;
    final Color chipBg = increasesRisk ? AppTheme.riskHighBg : AppTheme.riskLowBg;
    final IconData chipIcon =
        increasesRisk ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded;
    final String directionLabel = increasesRisk ? 'Tăng rủi ro' : 'Giảm rủi ro';
    final double ratio = (factor.shapValue.abs() / maxAbsShap).clamp(0.08, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(
              factor.feature,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.headingNavy,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: chipBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(chipIcon, size: 13, color: chipColor),
                  const SizedBox(width: 4),
                  Text(
                    directionLabel,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: chipColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                'Giá trị: ${factor.rawValue.toStringAsFixed(1)}',
                style: const TextStyle(fontSize: 12, color: AppTheme.bodyText),
              ),
            ),
            Text(
              'SHAP: ${factor.shapValue >= 0 ? '+' : ''}${factor.shapValue.toStringAsFixed(3)}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: chipColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: AppTheme.backgroundLight,
            valueColor: AlwaysStoppedAnimation<Color>(chipColor.withValues(alpha: 0.78)),
          ),
        ),
      ],
    );
  }

  Widget _buildPersistenceBanner(BuildContext context) {
    if (result.persisted) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.riskLowBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.riskLow.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.cloud_done, color: AppTheme.riskLow, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Đã lưu hồ sơ vào PostgreSQL (Mã hồ sơ: #${result.recordId ?? "N/A"})',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.riskLow),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.riskMediumBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.riskMedium.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.cloud_off, color: AppTheme.riskMedium, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                result.persistenceMessage.isNotEmpty
                    ? result.persistenceMessage
                    : 'Chưa kết nối CSDL PostgreSQL (Hoạt động ở chế độ Graceful)',
                style: const TextStyle(fontSize: 12.5, color: AppTheme.riskMedium, fontWeight: FontWeight.w600),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildMetricColumn(String label, String value, Color color, String sublabel) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppTheme.bodyText, fontWeight: FontWeight.w500),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: 0.3,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sublabel,
            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
