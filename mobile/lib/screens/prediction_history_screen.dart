import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/prediction_history.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/banking_components.dart';

class PredictionHistoryScreen extends StatefulWidget {
  final Future<PredictionHistoryResponse> Function({int page, int pageSize})?
      historyLoader;

  const PredictionHistoryScreen({super.key, this.historyLoader});

  @override
  State<PredictionHistoryScreen> createState() => _PredictionHistoryScreenState();
}

class _PredictionHistoryScreenState extends State<PredictionHistoryScreen> {
  static const int _pageSize = 10;

  List<PredictionHistoryItem> _items = [];
  bool _isLoading = true;
  bool _isPageLoading = false;
  String? _errorMessage;
  int _currentPage = 1;
  int _totalRecords = 0;

  final ScrollController _scrollController = ScrollController();
  final NumberFormat _currencyFormat =
      NumberFormat.currency(locale: 'vi_VN', symbol: 'NT\$', decimalDigits: 0);

  int get _totalPages => _totalRecords <= 0 ? 1 : (_totalRecords / _pageSize).ceil();

  @override
  void initState() {
    super.initState();
    _fetchHistory(page: 1, showFullLoading: true);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchHistory({int page = 1, bool showFullLoading = false}) async {
    final targetPage = page < 1 ? 1 : page;
    setState(() {
      if (showFullLoading || _items.isEmpty) {
        _isLoading = true;
      } else {
        _isPageLoading = true;
      }
      _errorMessage = null;
    });

    try {
      final loader = widget.historyLoader ?? ApiService.getHistory;
      final response = await loader(page: targetPage, pageSize: _pageSize);

      if (!mounted) return;

      final totalPages = response.total <= 0 ? 1 : (response.total / _pageSize).ceil();
      if (response.items.isEmpty && targetPage > totalPages && response.total > 0) {
        await _fetchHistory(page: totalPages, showFullLoading: showFullLoading);
        return;
      }

      setState(() {
        _items = response.items;
        _totalRecords = response.total;
        _currentPage = targetPage;
        _isLoading = false;
        _isPageLoading = false;
      });

      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
          _isPageLoading = false;
        });
      }
    }
  }

  void _goToPage(int page) {
    if (_isLoading || _isPageLoading) return;
    if (page < 1 || page > _totalPages || page == _currentPage) return;
    _fetchHistory(page: page);
  }

  List<int?> _visiblePageNumbers() {
    final total = _totalPages;
    if (total <= 5) {
      return List<int?>.generate(total, (i) => i + 1);
    }

    if (_currentPage <= 3) {
      return [1, 2, 3, 4, null, total];
    }
    if (_currentPage >= total - 2) {
      return [1, null, total - 3, total - 2, total - 1, total];
    }
    return [1, null, _currentPage - 1, _currentPage, _currentPage + 1, null, total];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('LỊCH SỬ ĐÁNH GIÁ RỦI RO'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Làm mới dữ liệu',
            onPressed: () => _fetchHistory(page: 1, showFullLoading: true),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryGreen,
        onRefresh: () => _fetchHistory(page: _currentPage, showFullLoading: false),
        child: _buildBody(),
      ),
    );
  }

  Widget _buildCenteredScrollState(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: ResponsivePageContainer(
                maxWidth: 640,
                padding: const EdgeInsets.all(24),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return _buildCenteredScrollState(
        const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppTheme.primaryGreen),
            SizedBox(height: 14),
            Text(
              'Đang tải lịch sử đánh giá từ PostgreSQL...',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.bodyText, fontSize: 13.5),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return _buildCenteredScrollState(
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_outlined, color: AppTheme.riskHigh, size: 54),
            const SizedBox(height: 14),
            const Text(
              'Không thể tải dữ liệu lịch sử',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.headingNavy),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.bodyText, fontSize: 13),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Thử lại'),
              onPressed: () => _fetchHistory(page: _currentPage, showFullLoading: true),
            ),
          ],
        ),
      );
    }

    if (_items.isEmpty) {
      return _buildCenteredScrollState(
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: AppTheme.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.assignment_outlined, size: 48, color: AppTheme.primaryGreen),
            ),
            const SizedBox(height: 16),
            const Text(
              'Chưa có hồ sơ đánh giá nào',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.headingNavy),
            ),
            const SizedBox(height: 6),
            const Text(
              'Các hồ sơ sau khi đánh giá rủi ro thành công sẽ tự động lưu trữ tại đây.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppTheme.bodyText),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Tải lại danh sách'),
              onPressed: () => _fetchHistory(page: 1, showFullLoading: true),
            ),
          ],
        ),
      );
    }

    final int startIndex = ((_currentPage - 1) * _pageSize) + 1;
    final int endIndex = startIndex + _items.length - 1;

    return Column(
      children: [
        // Thanh thông tin tổng số lượng hồ sơ & trang hiện tại
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: const BoxDecoration(
            color: AppTheme.primaryLight,
            border: Border(bottom: BorderSide(color: AppTheme.cardBorder)),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Row(
                children: [
                  const Icon(Icons.storage_outlined, size: 16, color: AppTheme.primaryGreen),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Cơ sở dữ liệu: $_totalRecords hồ sơ ($startIndex–$endIndex)',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryDark,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Trang $_currentPage/$_totalPages',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        if (_isPageLoading)
          const LinearProgressIndicator(
            minHeight: 2.5,
            color: AppTheme.primaryGreen,
            backgroundColor: AppTheme.primaryLight,
          ),

        // Danh sách hồ sơ lịch sử (tối đa 10 dòng/trang)
        Expanded(
          child: ListView.separated(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            itemCount: _items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 920),
                  child: _buildHistoryCard(_items[index]),
                ),
              );
            },
          ),
        ),

        // Thanh điều hướng phân trang (10 dòng / trang)
        _buildPaginationBar(),
      ],
    );
  }

  Widget _buildPaginationBar() {
    final pages = _visiblePageNumbers();
    final bool canPrev = _currentPage > 1 && !_isPageLoading;
    final bool canNext = _currentPage < _totalPages && !_isPageLoading;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppTheme.surfaceWhite,
        border: Border(top: BorderSide(color: AppTheme.cardBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final bool isWide = constraints.maxWidth >= 480;
              return FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildNavButton(
                      icon: Icons.chevron_left,
                      label: isWide ? 'Trước' : null,
                      tooltip: 'Trang trước',
                      enabled: canPrev,
                      onTap: () => _goToPage(_currentPage - 1),
                      iconAfterLabel: false,
                    ),
                    const SizedBox(width: 6),
                    for (final p in pages) ...[
                      if (p == null)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            '...',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2.5),
                          child: _buildPageNumberButton(p),
                        ),
                    ],
                    const SizedBox(width: 6),
                    _buildNavButton(
                      icon: Icons.chevron_right,
                      label: isWide ? 'Sau' : null,
                      tooltip: 'Trang sau',
                      enabled: canNext,
                      onTap: () => _goToPage(_currentPage + 1),
                      iconAfterLabel: true,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildNavButton({
    required IconData icon,
    required String? label,
    required String tooltip,
    required bool enabled,
    required VoidCallback onTap,
    required bool iconAfterLabel,
  }) {
    final Color fgColor = enabled ? AppTheme.primaryGreen : AppTheme.textMuted;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          padding: EdgeInsets.symmetric(horizontal: label != null ? 12 : 10),
          decoration: BoxDecoration(
            color: enabled ? AppTheme.surfaceWhite : AppTheme.backgroundLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: enabled ? AppTheme.primaryGreen.withValues(alpha: 0.45) : AppTheme.cardBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!iconAfterLabel) Icon(icon, size: 18, color: fgColor),
              if (label != null) ...[
                if (!iconAfterLabel) const SizedBox(width: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: fgColor,
                  ),
                ),
                if (iconAfterLabel) const SizedBox(width: 2),
              ],
              if (iconAfterLabel) Icon(icon, size: 18, color: fgColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPageNumberButton(int page) {
    final bool isSelected = page == _currentPage;
    return InkWell(
      onTap: (!_isPageLoading && !isSelected) ? () => _goToPage(page) : null,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryGreen : AppTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppTheme.primaryGreen : AppTheme.cardBorder,
          ),
        ),
        child: Text(
          '$page',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : AppTheme.headingNavy,
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryCard(PredictionHistoryItem item) {
    final double probPercent = item.defaultProbability * 100;
    final bool isDefault = item.defaultProbability >= 0.60;

    Color riskColor;
    Color riskBg;
    if (isDefault) {
      riskColor = AppTheme.riskHigh;
      riskBg = AppTheme.riskHighBg;
    } else if (item.riskLevel.toLowerCase().contains('medium')) {
      riskColor = AppTheme.riskMedium;
      riskBg = AppTheme.riskMediumBg;
    } else {
      riskColor = AppTheme.riskLow;
      riskBg = AppTheme.riskLowBg;
    }

    // Format thời gian hiển thị
    String formattedTime = item.createdAt;
    try {
      final parsed = DateTime.parse(item.createdAt).toLocal();
      formattedTime = DateFormat('dd/MM/yyyy HH:mm:ss').format(parsed);
    } catch (_) {}

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.backgroundLight,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppTheme.cardBorder),
                      ),
                      child: Text(
                        '#${item.id}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.headingNavy,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        formattedTime,
                        style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: riskBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isDefault ? 'DEFAULT' : 'NON-DEFAULT',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: riskColor,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 16, color: AppTheme.dividerColor),
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                final limitCol = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Hạn mức (LIMIT_BAL)', style: TextStyle(fontSize: 11, color: AppTheme.bodyText)),
                    const SizedBox(height: 2),
                    Text(
                      _currencyFormat.format(item.limitBal),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.headingNavy,
                      ),
                    ),
                  ],
                );
                final ageCol = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Độ tuổi (AGE)', style: TextStyle(fontSize: 11, color: AppTheme.bodyText)),
                    const SizedBox(height: 2),
                    Text(
                      '${item.age} tuổi',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.headingNavy,
                      ),
                    ),
                  ],
                );
                final probCol = Column(
                  crossAxisAlignment:
                      (constraints.maxWidth < 330 && textScale > 1.2)
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.end,
                  children: [
                    const Text('Xác suất vỡ nợ', style: TextStyle(fontSize: 11, color: AppTheme.bodyText)),
                    const SizedBox(height: 2),
                    Text(
                      '${probPercent.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: riskColor,
                      ),
                    ),
                  ],
                );

                if (constraints.maxWidth < 330 && textScale > 1.2) {
                  return Wrap(
                    spacing: 16,
                    runSpacing: 10,
                    children: [limitCol, ageCol, probCol],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: limitCol),
                    const SizedBox(width: 8),
                    Expanded(child: ageCol),
                    const SizedBox(width: 8),
                    probCol,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
