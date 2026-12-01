import 'package:flutter/material.dart';
import '../models/health_status.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/banking_components.dart';
import 'customer_input_form_screen.dart';
import 'prediction_history_screen.dart';
import 'settings_screen.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  HealthStatus? _healthStatus;
  bool _isLoadingHealth = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkServerStatus();
  }

  Future<void> _checkServerStatus() async {
    setState(() {
      _isLoadingHealth = true;
      _errorMessage = null;
    });

    try {
      final status = await ApiService.checkHealth();
      if (mounted) {
        setState(() {
          _healthStatus = status;
          _isLoadingHealth = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoadingHealth = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('ĐÁNH GIÁ RỦI RO TÍN DỤNG'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Cài đặt kết nối máy chủ',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
              _checkServerStatus();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryGreen,
        onRefresh: _checkServerStatus,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SafeArea(
            top: false,
            child: ResponsivePageContainer(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Academic Header Banner phong cách ngân hàng (Không bao giờ tràn)
                  const BankingHeader(
                    title: 'ỨNG DỤNG MACHINE LEARNING TRONG DỰ BÁO RỦI RO TÍN DỤNG',
                    subtitle: 'Phân loại rủi ro vỡ nợ khách hàng thẻ tín dụng (Default Risk Scoring)',
                    studentName: 'Nguyễn Trọng Thể',
                    studentId: '1150080117',
                  ),

                  const SizedBox(height: 16),

                  // 2. Chức năng Nghiệp vụ Chính (VCB Primary Action Cards)
                  const SectionTitle(
                    title: 'Nghiệp vụ Đánh giá Rủi ro Tín dụng',
                    subtitle: 'Hệ sinh thái Hỗ trợ ra Quyết định (Decision Support System)',
                  ),
                  const SizedBox(height: 4),

                  _buildPrimaryActionsGrid(context),

                  const SizedBox(height: 18),

                  // 3. Thông số Mô hình Tuyển chọn (Chương 3)
                  const SectionTitle(
                    title: 'Mô hình Tuyển chọn (XGBoost Tuned)',
                    subtitle: 'Huấn luyện trên 23,972 mẫu & kiểm định độc lập trên 5,993 mẫu',
                    icon: Icons.verified_outlined,
                  ),
                  const SizedBox(height: 4),

                  _buildModelMetricsCard(context),

                  const SizedBox(height: 18),

                  // 4. Trạng thái Hệ thống Kết nối (Khu vực thông tin phụ - Chống tràn 100%)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Expanded(
                        child: SectionTitle(
                          title: 'Trạng thái Hạ tầng Kết nối',
                          subtitle: 'FastAPI REST, ML Pipeline & PostgreSQL',
                          icon: Icons.dns_outlined,
                        ),
                      ),
                      if (_isLoadingHealth)
                        const SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: AppTheme.primaryGreen,
                              ),
                            ),
                          ),
                        )
                      else
                        IconButton(
                          icon: const Icon(Icons.refresh, size: 22, color: AppTheme.primaryGreen),
                          onPressed: _checkServerStatus,
                          tooltip: 'Kiểm tra kết nối lại',
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  _buildInfrastructureStatus(context),

                  const SizedBox(height: 22),

                  // 5. Academic Footer
                  const Center(
                    child: Text(
                      'Khóa luận Tốt nghiệp Đại học — Ngành Công nghệ Thông tin\n'
                      'Trường ĐH Tài nguyên & Môi trường TP.HCM (HCMUNRE)\n'
                      'Giảng viên hướng dẫn: TS. Dương Thị Thúy Nga',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.bodyText,
                        height: 1.45,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryActionsGrid(BuildContext context) {
    final riskCard = BankingActionCard(
      title: 'Đánh giá Rủi ro Khách hàng',
      subtitle: 'Nhập 23 thuộc tính tài chính & nhân khẩu học để tính xác suất vỡ nợ qua XGBoost',
      icon: Icons.analytics_outlined,
      iconColor: AppTheme.primaryGreen,
      iconBgColor: AppTheme.primaryLight,
      trailingBadge: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppTheme.primaryGreen,
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Text(
          'Mô hình 0.60',
          style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
        ),
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const CustomerInputFormScreen(),
          ),
        );
      },
    );

    final historyCard = BankingActionCard(
      title: 'Lịch sử Đánh giá Rủi ro',
      subtitle: 'Truy xuất hồ sơ dự báo được lưu trữ trong cơ sở dữ liệu PostgreSQL 16',
      icon: Icons.history_edu,
      iconColor: AppTheme.headingNavy,
      iconBgColor: const Color(0xFFEAEFF4),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const PredictionHistoryScreen(),
          ),
        );
      },
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        if (constraints.maxWidth >= 700 && textScale <= 1.2) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: riskCard),
                const SizedBox(width: 12),
                Expanded(child: historyCard),
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            riskCard,
            const SizedBox(height: 12),
            historyCard,
          ],
        );
      },
    );
  }

  Widget _buildModelMetricsCard(BuildContext context) {
    final metrics = [
      (title: 'Mô hình', value: 'XGBoost Tuned', icon: Icons.psychology_outlined),
      (title: 'Ngưỡng (Threshold)', value: '0.60 (Tối ưu)', icon: Icons.tune),
      (title: 'ROC-AUC', value: '0.7769', icon: null),
      (title: 'PR-AUC', value: '0.5620', icon: null),
      (title: 'F1-Score', value: '0.5335', icon: null),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final bool useThreeBottomCols = constraints.maxWidth >= 340 && textScale <= 1.2;

            if (!useThreeBottomCols) {
              // Trên màn hình rất hẹp (320px) hoặc phóng chữ lớn, dùng 2 cột rộng rãi (hàng cuối 1 cột đủ rộng)
              final double itemWidth = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (int i = 0; i < metrics.length; i++)
                    SizedBox(
                      width: i == metrics.length - 1 ? constraints.maxWidth : itemWidth,
                      child: _buildMetricTile(metrics[i].title, metrics[i].value, metrics[i].icon),
                    ),
                ],
              );
            }

            if (constraints.maxWidth >= 720) {
              return Row(
                children: [
                  for (int i = 0; i < metrics.length; i++) ...[
                    Expanded(
                      flex: i < 2 ? 3 : 2,
                      child: _buildMetricTile(metrics[i].title, metrics[i].value, metrics[i].icon),
                    ),
                    if (i < metrics.length - 1) const SizedBox(width: 8),
                  ],
                ],
              );
            }

            return Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _buildMetricTile(metrics[0].title, metrics[0].value, metrics[0].icon)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildMetricTile(metrics[1].title, metrics[1].value, metrics[1].icon)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _buildMetricTile(metrics[2].title, metrics[2].value, metrics[2].icon)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildMetricTile(metrics[3].title, metrics[3].value, metrics[3].icon)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildMetricTile(metrics[4].title, metrics[4].value, metrics[4].icon)),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMetricTile(String title, String value, IconData? icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.backgroundLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.cardBorder, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: AppTheme.primaryGreen),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.bodyText,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppTheme.headingNavy,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildInfrastructureStatus(BuildContext context) {
    if (_healthStatus != null) {
      final tiles = [
        SystemStatusTile(
          title: 'FastAPI Backend Engine',
          statusText: 'Hoạt động bình thường (v${_healthStatus!.apiVersion})',
          isOnline: _healthStatus!.isHealthy,
          icon: Icons.api,
        ),
        SystemStatusTile(
          title: 'XGBoost Model Pipeline',
          statusText: _healthStatus!.modelReady ? 'Đã tải mô hình (Ngưỡng 0.60)' : 'Chưa tải mô hình',
          isOnline: _healthStatus!.modelReady,
          icon: Icons.memory,
        ),
        SystemStatusTile(
          title: 'Cơ sở dữ liệu PostgreSQL',
          statusText: _healthStatus!.databaseConnected
              ? 'Đã kết nối (credit_app schema)'
              : 'Mất kết nối (Chế độ Graceful)',
          isOnline: _healthStatus!.databaseConnected,
          icon: Icons.storage,
        ),
      ];

      return LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(1.0);
          if (constraints.maxWidth >= 720 && textScale <= 1.2) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < tiles.length; i++) ...[
                  Expanded(child: tiles[i]),
                  if (i < tiles.length - 1) const SizedBox(width: 10),
                ],
              ],
            );
          }
          return Column(
            children: [
              for (int i = 0; i < tiles.length; i++) ...[
                tiles[i],
                if (i < tiles.length - 1) const SizedBox(height: 8),
              ],
            ],
          );
        },
      );
    }

    if (_errorMessage != null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.riskHighBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.riskHigh.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.cloud_off, color: AppTheme.riskHigh, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Không thể kết nối máy chủ FastAPI',
                        style: TextStyle(
                          color: AppTheme.riskHigh,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(color: AppTheme.headingNavy, fontSize: 12),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.riskHigh,
                side: const BorderSide(color: AppTheme.riskHigh),
              ),
              icon: const Icon(Icons.settings, size: 18),
              label: const Text('Mở Cài đặt API Base URL'),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
                _checkServerStatus();
              },
            ),
          ],
        ),
      );
    }

    return const Center(
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Text(
          'Đang kiểm tra kết nối tới máy chủ...',
          style: TextStyle(color: AppTheme.bodyText, fontSize: 13),
        ),
      ),
    );
  }
}
