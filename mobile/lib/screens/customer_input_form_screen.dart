import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/customer_input.dart';
import '../models/prediction_result.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/banking_components.dart';
import 'prediction_result_screen.dart';

class _LabeledOption {
  final int value;
  final String menuLabel;
  final String selectedLabel;

  const _LabeledOption({
    required this.value,
    required this.menuLabel,
    String? selectedLabel,
  }) : selectedLabel = selectedLabel ?? menuLabel;
}

class CustomerInputFormScreen extends StatefulWidget {
  final Future<PredictionResult> Function(CustomerInput input)? predictHandler;

  const CustomerInputFormScreen({super.key, this.predictHandler});

  @override
  State<CustomerInputFormScreen> createState() => _CustomerInputFormScreenState();
}

class _CustomerInputFormScreenState extends State<CustomerInputFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Bộ điều khiển cho các trường số học
  late TextEditingController _limitBalCtrl;
  late TextEditingController _ageCtrl;

  // Trường phân loại (Categorical)
  int _sex = 2; // 1: Nam, 2: Nữ
  int _education = 2; // 1: Sau đại học, 2: Đại học, 3: THPT, 4: Khác
  int _marriage = 2; // 1: Đã kết hôn, 2: Độc thân, 3: Khác

  // Trạng thái thanh toán 6 tháng từ T9/2005 (PAY_0) đến T4/2005 (PAY_6)
  late List<int> _payStatus;

  // Dư nợ hóa đơn 6 tháng (BILL_AMT1 .. BILL_AMT6)
  late List<TextEditingController> _billCtrls;

  // Số tiền đã thanh toán 6 tháng (PAY_AMT1 .. PAY_AMT6)
  late List<TextEditingController> _payCtrls;

  bool _isSubmitting = false;
  String _activePresetKey = 'normal';

  // Tên tháng tương ứng từ T9/2005 đến T4/2005
  static const List<String> _monthNames = [
    'Tháng 9/2005 (Kỳ gần nhất)',
    'Tháng 8/2005',
    'Tháng 7/2005',
    'Tháng 6/2005',
    'Tháng 5/2005',
    'Tháng 4/2005 (Kỳ xa nhất)',
  ];

  static const List<String> _shortMonths = [
    'T9/2005',
    'T8/2005',
    'T7/2005',
    'T6/2005',
    'T5/2005',
    'T4/2005',
  ];

  static const List<int> _payFieldIndices = [0, 2, 3, 4, 5, 6];

  static const List<_LabeledOption> _sexOptions = [
    _LabeledOption(value: 1, menuLabel: '1 – Nam'),
    _LabeledOption(value: 2, menuLabel: '2 – Nữ'),
  ];

  static const List<_LabeledOption> _educationOptions = [
    _LabeledOption(value: 1, menuLabel: '1 – Sau đại học'),
    _LabeledOption(value: 2, menuLabel: '2 – Đại học'),
    _LabeledOption(
      value: 3,
      menuLabel: '3 – Trung học phổ thông',
      selectedLabel: '3 – THPT',
    ),
    _LabeledOption(value: 4, menuLabel: '4 – Khác'),
  ];

  static const List<_LabeledOption> _marriageOptions = [
    _LabeledOption(value: 1, menuLabel: '1 – Đã kết hôn'),
    _LabeledOption(value: 2, menuLabel: '2 – Độc thân'),
    _LabeledOption(value: 3, menuLabel: '3 – Khác'),
  ];

  static const List<_LabeledOption> _payStatusOptions = [
    _LabeledOption(value: -2, menuLabel: '-2: Không dùng'),
    _LabeledOption(value: -1, menuLabel: '-1: Trả đủ đúng hạn'),
    _LabeledOption(value: 0, menuLabel: '0: Trả tối thiểu'),
    _LabeledOption(value: 1, menuLabel: '1: Chậm 1 tháng'),
    _LabeledOption(value: 2, menuLabel: '2: Chậm 2 tháng'),
    _LabeledOption(value: 3, menuLabel: '3: Chậm 3 tháng'),
    _LabeledOption(value: 4, menuLabel: '4: Chậm 4 tháng'),
    _LabeledOption(value: 5, menuLabel: '5: Chậm 5 tháng'),
    _LabeledOption(value: 6, menuLabel: '6: Chậm 6 tháng'),
    _LabeledOption(value: 7, menuLabel: '7: Chậm 7 tháng'),
    _LabeledOption(value: 8, menuLabel: '8: Chậm từ 8 tháng trở lên'),
  ];

  @override
  void initState() {
    super.initState();
    _initControllersWithPreset(CustomerInput.presetNormal());
  }

  void _initControllersWithPreset(CustomerInput preset) {
    _limitBalCtrl = TextEditingController(text: preset.limitBal.toInt().toString());
    _ageCtrl = TextEditingController(text: preset.age.toString());
    _sex = preset.sex;
    _education = preset.education;
    _marriage = preset.marriage;

    _payStatus = [
      preset.pay0,
      preset.pay2,
      preset.pay3,
      preset.pay4,
      preset.pay5,
      preset.pay6,
    ];

    _billCtrls = [
      TextEditingController(text: preset.billAmt1.toInt().toString()),
      TextEditingController(text: preset.billAmt2.toInt().toString()),
      TextEditingController(text: preset.billAmt3.toInt().toString()),
      TextEditingController(text: preset.billAmt4.toInt().toString()),
      TextEditingController(text: preset.billAmt5.toInt().toString()),
      TextEditingController(text: preset.billAmt6.toInt().toString()),
    ];

    _payCtrls = [
      TextEditingController(text: preset.payAmt1.toInt().toString()),
      TextEditingController(text: preset.payAmt2.toInt().toString()),
      TextEditingController(text: preset.payAmt3.toInt().toString()),
      TextEditingController(text: preset.payAmt4.toInt().toString()),
      TextEditingController(text: preset.payAmt5.toInt().toString()),
      TextEditingController(text: preset.payAmt6.toInt().toString()),
    ];
  }

  void _applyPreset(CustomerInput preset, String presetName, String presetKey) {
    if (_isSubmitting) return;
    setState(() {
      _activePresetKey = presetKey;
      _limitBalCtrl.text = preset.limitBal.toInt().toString();
      _ageCtrl.text = preset.age.toString();
      _sex = preset.sex;
      _education = preset.education;
      _marriage = preset.marriage;

      _payStatus = [
        preset.pay0,
        preset.pay2,
        preset.pay3,
        preset.pay4,
        preset.pay5,
        preset.pay6,
      ];

      _billCtrls[0].text = preset.billAmt1.toInt().toString();
      _billCtrls[1].text = preset.billAmt2.toInt().toString();
      _billCtrls[2].text = preset.billAmt3.toInt().toString();
      _billCtrls[3].text = preset.billAmt4.toInt().toString();
      _billCtrls[4].text = preset.billAmt5.toInt().toString();
      _billCtrls[5].text = preset.billAmt6.toInt().toString();

      _payCtrls[0].text = preset.payAmt1.toInt().toString();
      _payCtrls[1].text = preset.payAmt2.toInt().toString();
      _payCtrls[2].text = preset.payAmt3.toInt().toString();
      _payCtrls[3].text = preset.payAmt4.toInt().toString();
      _payCtrls[4].text = preset.payAmt5.toInt().toString();
      _payCtrls[5].text = preset.payAmt6.toInt().toString();
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã nạp hồ sơ mẫu: $presetName'),
        duration: const Duration(milliseconds: 1400),
        backgroundColor: AppTheme.primaryGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _limitBalCtrl.dispose();
    _ageCtrl.dispose();
    for (final c in _billCtrls) {
      c.dispose();
    }
    for (final c in _payCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng kiểm tra và hoàn thiện các trường dữ liệu bắt buộc.'),
          backgroundColor: AppTheme.riskHigh,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final input = CustomerInput(
        limitBal: double.parse(_limitBalCtrl.text.trim()),
        age: int.parse(_ageCtrl.text.trim()),
        sex: _sex,
        education: _education,
        marriage: _marriage,
        pay0: _payStatus[0],
        pay2: _payStatus[1],
        pay3: _payStatus[2],
        pay4: _payStatus[3],
        pay5: _payStatus[4],
        pay6: _payStatus[5],
        billAmt1: double.parse(_billCtrls[0].text.trim()),
        billAmt2: double.parse(_billCtrls[1].text.trim()),
        billAmt3: double.parse(_billCtrls[2].text.trim()),
        billAmt4: double.parse(_billCtrls[3].text.trim()),
        billAmt5: double.parse(_billCtrls[4].text.trim()),
        billAmt6: double.parse(_billCtrls[5].text.trim()),
        payAmt1: double.parse(_payCtrls[0].text.trim()),
        payAmt2: double.parse(_payCtrls[1].text.trim()),
        payAmt3: double.parse(_payCtrls[2].text.trim()),
        payAmt4: double.parse(_payCtrls[3].text.trim()),
        payAmt5: double.parse(_payCtrls[4].text.trim()),
        payAmt6: double.parse(_payCtrls[5].text.trim()),
      );

      final predictor = widget.predictHandler ?? ApiService.predict;
      final result = await predictor(input);

      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PredictionResultScreen(result: result, input: input),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });

        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.error_outline, color: AppTheme.riskHigh, size: 24),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Lỗi Đánh Giá Rủi Ro',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: Text(
              e.toString(),
              style: const TextStyle(fontSize: 13.5, height: 1.4),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'Đóng',
                  style: TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('HỒ SƠ KHÁCH HÀNG (23 BIẾN)'),
        ),
      ),
      body: Form(
        key: _formKey,
        child: AbsorbPointer(
          absorbing: _isSubmitting,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: SafeArea(
              top: false,
              child: ResponsivePageContainer(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Thanh chọn nhanh dữ liệu mẫu phong cách Ngân hàng
                    _buildPresetsBar(),

                    const SizedBox(height: 16),

                    // Phân đoạn 1: Thông tin khách hàng và hạn mức
                    const SectionTitle(
                      title: '1. Thông tin khách hàng và hạn mức',
                      subtitle: 'Hạn mức tín dụng được cấp và thông tin nhân khẩu học cơ bản',
                      icon: Icons.badge_outlined,
                    ),
                    _buildDemographicsCard(),

                    const SizedBox(height: 16),

                    // Phân đoạn 2: Lịch sử trả nợ (6 tháng)
                    const SectionTitle(
                      title: '2. Lịch sử trả nợ (6 tháng)',
                      subtitle: '-2: Không dùng, -1: Trả đủ, 0: Trả tối thiểu, 1–8: Chậm n tháng',
                      icon: Icons.history,
                    ),
                    _buildPaymentStatusCard(),

                    const SizedBox(height: 16),

                    // Phân đoạn 3: Dư nợ sao kê hóa đơn (NT$)
                    const SectionTitle(
                      title: '3. Dư nợ sao kê hóa đơn (NT\$)',
                      subtitle: 'Số tiền nợ ghi nhận trong sao kê thẻ từ T9/2005 đến T4/2005',
                      icon: Icons.receipt_long_outlined,
                    ),
                    _buildBillAmountsCard(),

                    const SizedBox(height: 16),

                    // Phân đoạn 4: Số tiền khách hàng đã thanh toán (NT$)
                    const SectionTitle(
                      title: '4. Số tiền khách hàng đã thanh toán (NT\$)',
                      subtitle: 'Số tiền thực tế khách hàng đã thanh toán trong kỳ sao kê trước',
                      icon: Icons.price_check_outlined,
                    ),
                    _buildPaymentAmountsCard(),

                    const SizedBox(height: 22),

                    // Nút Submit Đánh giá Rủi ro phong cách Banking VCB
                    ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitForm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        disabledBackgroundColor: AppTheme.primaryGreen.withValues(alpha: 0.72),
                        disabledForegroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 2,
                      ),
                      child: _isSubmitting
                          ? const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                ),
                                SizedBox(width: 12),
                                Flexible(
                                  child: Text(
                                    'Đang đánh giá rủi ro qua XGBoost Tuned...',
                                    style: TextStyle(fontSize: 15, color: Colors.white),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.verified_outlined, color: Colors.white, size: 20),
                                SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'ĐÁNH GIÁ RỦI RO',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPresetsBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Dữ liệu mẫu thử nghiệm:',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.headingNavy),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildPresetButton(
              presetKey: 'low',
              label: 'Mẫu rủi ro thấp',
              icon: Icons.verified_user_outlined,
              fgColor: AppTheme.riskLow,
              bgColor: AppTheme.riskLowBg,
              onTap: () => _applyPreset(CustomerInput.presetLowRisk(), 'Mẫu rủi ro thấp', 'low'),
            ),
            _buildPresetButton(
              presetKey: 'normal',
              label: 'Mẫu khách hàng thông thường',
              icon: Icons.person_outline,
              fgColor: AppTheme.primaryGreen,
              bgColor: AppTheme.primaryLight,
              onTap: () => _applyPreset(CustomerInput.presetNormal(), 'Mẫu khách hàng thông thường', 'normal'),
            ),
            _buildPresetButton(
              presetKey: 'high',
              label: 'Mẫu rủi ro cao',
              icon: Icons.warning_amber_rounded,
              fgColor: AppTheme.riskHigh,
              bgColor: AppTheme.riskHighBg,
              onTap: () => _applyPreset(CustomerInput.presetHighRisk(), 'Mẫu rủi ro cao', 'high'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPresetButton({
    required String presetKey,
    required String label,
    required IconData icon,
    required Color fgColor,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    final bool isSelected = _activePresetKey == presetKey;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? fgColor : fgColor.withValues(alpha: 0.35),
              width: isSelected ? 1.6 : 1,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: fgColor),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: fgColor,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDemographicsCard() {
    final limitField = TextFormField(
      controller: _limitBalCtrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      scrollPadding: const EdgeInsets.only(bottom: 100),
      decoration: const InputDecoration(
        labelText: 'Hạn mức tín dụng (LIMIT_BAL) *',
        helperText: 'Đơn vị: NT\$ (Tân Đài tệ). Ví dụ: 200000',
        suffixText: 'NT\$',
        prefixIcon: Icon(Icons.credit_card, color: AppTheme.primaryGreen, size: 20),
      ),
      validator: (v) {
        if (v == null || v.trim().isEmpty) return 'Bắt buộc nhập hạn mức';
        final val = double.tryParse(v.trim());
        if (val == null || val <= 0) return 'Hạn mức phải là số dương lớn hơn 0';
        return null;
      },
    );

    final ageField = TextFormField(
      controller: _ageCtrl,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      textInputAction: TextInputAction.next,
      scrollPadding: const EdgeInsets.only(bottom: 100),
      decoration: const InputDecoration(
        labelText: 'Độ tuổi (AGE) *',
        helperText: 'Từ 18 đến 100 tuổi',
        prefixIcon: Icon(Icons.cake_outlined, color: AppTheme.primaryGreen, size: 20),
      ),
      validator: (v) {
        if (v == null || v.trim().isEmpty) return 'Bắt buộc nhập độ tuổi';
        final val = int.tryParse(v.trim());
        if (val == null || val < 18 || val > 100) return 'Độ tuổi hợp lệ từ 18 đến 100';
        return null;
      },
    );

    final sexField = _buildDropdownField(
      value: _sex,
      labelText: 'Giới tính (SEX)',
      prefixIcon: Icons.people_outline,
      options: _sexOptions,
      onChanged: (val) => setState(() => _sex = val),
    );

    final educationField = _buildDropdownField(
      value: _education,
      labelText: 'Trình độ học vấn (EDUCATION)',
      prefixIcon: Icons.school_outlined,
      options: _educationOptions,
      onChanged: (val) => setState(() => _education = val),
    );

    final marriageField = _buildDropdownField(
      value: _marriage,
      labelText: 'Tình trạng hôn nhân (MARRIAGE)',
      prefixIcon: Icons.favorite_outline,
      options: _marriageOptions,
      onChanged: (val) => setState(() => _marriage = val),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final bool twoColsAgeSex = constraints.maxWidth >= 460 && textScale <= 1.15;
            final bool twoColsEduMar = constraints.maxWidth >= 560 && textScale <= 1.15;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                limitField,
                const SizedBox(height: 14),
                if (twoColsAgeSex)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: ageField),
                      const SizedBox(width: 12),
                      Expanded(child: sexField),
                    ],
                  )
                else ...[
                  ageField,
                  const SizedBox(height: 14),
                  sexField,
                ],
                const SizedBox(height: 14),
                if (twoColsEduMar)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: educationField),
                      const SizedBox(width: 12),
                      Expanded(child: marriageField),
                    ],
                  )
                else ...[
                  educationField,
                  const SizedBox(height: 14),
                  marriageField,
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildDropdownField({
    required int value,
    String? labelText,
    IconData? prefixIcon,
    EdgeInsetsGeometry? contentPadding,
    required List<_LabeledOption> options,
    required ValueChanged<int> onChanged,
  }) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      isExpanded: true,
      itemHeight: null,
      decoration: InputDecoration(
        labelText: labelText,
        contentPadding: contentPadding,
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, color: AppTheme.primaryGreen, size: 20)
            : null,
      ),
      selectedItemBuilder: (context) => [
        for (final opt in options)
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              opt.selectedLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      items: [
        for (final opt in options)
          DropdownMenuItem<int>(
            value: opt.value,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                opt.menuLabel,
                softWrap: true,
              ),
            ),
          ),
      ],
      onChanged: (val) {
        if (val != null) onChanged(val);
      },
    );
  }

  Widget _buildPaymentStatusCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final bool twoColumnRow = constraints.maxWidth >= 480 && textScale <= 1.15;

            return Column(
              children: [
                for (int i = 0; i < 6; i++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: _buildPaymentMonthItem(
                      monthLabel: _monthNames[i],
                      fieldCode: 'PAY_${_payFieldIndices[i]}',
                      value: _payStatus[i],
                      twoColumnRow: twoColumnRow,
                      onChanged: (val) => setState(() => _payStatus[i] = val),
                    ),
                  ),
                  if (i < 5) const Divider(height: 10, color: AppTheme.dividerColor),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPaymentMonthItem({
    required String monthLabel,
    required String fieldCode,
    required int value,
    required bool twoColumnRow,
    required ValueChanged<int> onChanged,
  }) {
    final dropdown = _buildDropdownField(
      value: value,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      options: _payStatusOptions,
      onChanged: onChanged,
    );

    if (twoColumnRow) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  monthLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: AppTheme.headingNavy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Trường $fieldCode',
                  style: const TextStyle(fontSize: 11.5, color: AppTheme.bodyText),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(flex: 5, child: dropdown),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                monthLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                  color: AppTheme.headingNavy,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.backgroundLight,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppTheme.cardBorder),
              ),
              child: Text(
                fieldCode,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.bodyText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        dropdown,
      ],
    );
  }

  Widget _buildBillAmountsCard() {
    return _buildAmountGridCard(
      buildField: (i) => TextFormField(
        controller: _billCtrls[i],
        keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
        textInputAction: TextInputAction.next,
        scrollPadding: const EdgeInsets.only(bottom: 100),
        decoration: InputDecoration(
          labelText: 'Dư nợ ${_shortMonths[i]} (BILL_AMT${i + 1})',
          helperText: i == 0
              ? 'Kỳ gần nhất (có thể âm nếu trả thừa)'
              : (i == 5 ? 'Kỳ xa nhất' : null),
          suffixText: 'NT\$',
          prefixIcon: const Icon(Icons.receipt, color: AppTheme.primaryGreen, size: 18),
        ),
        validator: (v) {
          if (v == null || v.trim().isEmpty) return 'Bắt buộc nhập số tiền';
          if (double.tryParse(v.trim()) == null) return 'Phải là số hợp lệ';
          return null;
        },
      ),
    );
  }

  Widget _buildPaymentAmountsCard() {
    return _buildAmountGridCard(
      buildField: (i) => TextFormField(
        controller: _payCtrls[i],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: i == 5 ? TextInputAction.done : TextInputAction.next,
        scrollPadding: const EdgeInsets.only(bottom: 110),
        decoration: InputDecoration(
          labelText: 'Thanh toán ${_shortMonths[i]} (PAY_AMT${i + 1})',
          helperText: i == 0 ? 'Kỳ gần nhất' : (i == 5 ? 'Kỳ xa nhất' : null),
          suffixText: 'NT\$',
          prefixIcon: const Icon(Icons.payments_outlined, color: AppTheme.primaryGreen, size: 18),
        ),
        validator: (v) {
          if (v == null || v.trim().isEmpty) return 'Bắt buộc nhập số tiền';
          final val = double.tryParse(v.trim());
          if (val == null || val < 0) return 'Số tiền thanh toán phải >= 0';
          return null;
        },
      ),
    );
  }

  Widget _buildAmountGridCard({required Widget Function(int index) buildField}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final bool useTwoColumns = constraints.maxWidth >= 560 && textScale <= 1.15;

            if (!useTwoColumns) {
              return Column(
                children: [
                  for (int i = 0; i < 6; i++) ...[
                    buildField(i),
                    if (i < 5) const SizedBox(height: 12),
                  ],
                ],
              );
            }

            return Column(
              children: [
                for (int row = 0; row < 3; row++) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: buildField(row * 2)),
                      const SizedBox(width: 12),
                      Expanded(child: buildField(row * 2 + 1)),
                    ],
                  ),
                  if (row < 2) const SizedBox(height: 12),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
