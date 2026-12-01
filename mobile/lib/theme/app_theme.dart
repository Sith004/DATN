import 'package:flutter/material.dart';

/// Design System phong cách Ngân hàng Hiện đại (VCB-Inspired Financial Banking)
/// Được xây dựng riêng cho Đề tài Nghiên cứu Rủi ro Tín dụng DATN - Nguyễn Trọng Thể
class AppTheme {
  static const String fontFamily = 'AppRoboto';

  // ── 1. Bảng màu Nhận diện Cốt lõi (Core Brand Palette) ──────────────────────
  static const Color primaryGreen = Color(0xFF087C45); // Xanh lá tài chính VCB-inspired
  static const Color primaryDark = Color(0xFF065E34);  // Xanh lá đậm (Gradient / AppBar)
  static const Color primaryLight = Color(0xFFE8F5EE); // Nền xanh nhạt cho chip & badge
  static const Color accentGold = Color(0xFFE5A93C);   // Màu điểm xuyết vàng hoàng kim

  // ── 2. Nền và Bề mặt (Background & Surfaces) ──────────────────────────────
  static const Color backgroundLight = Color(0xFFF5F7FA); // Nền xám mát ngân hàng
  static const Color surfaceWhite = Color(0xFFFFFFFF);    // Bề mặt thẻ trắng sáng
  static const Color cardBorder = Color(0xFFE1E7ED);       // Đường viền thẻ thanh lịch
  static const Color dividerColor = Color(0xFFEAEFF4);

  // ── 3. Màu Văn bản (Typography Colors) ────────────────────────────────────
  static const Color headingNavy = Color(0xFF1F2937);      // Văn bản chính tương phản cao
  static const Color bodyText = Color(0xFF64748B);         // Văn bản phụ rõ ràng
  static const Color textMuted = Color(0xFF64748B);        // Chú thích / nhãn phụ

  // ── 4. Màu Đánh giá Rủi ro (Risk & Status Semantic Colors) ─────────────────
  // Rủi ro Thấp (< 30% default prob)
  static const Color riskLow = Color(0xFF087C45);
  static const Color riskLowBg = Color(0xFFEAF7EE);

  // Rủi ro Trung bình / Ranh giới (30% - 59%)
  static const Color riskMedium = Color(0xFFD97706);
  static const Color riskMediumBg = Color(0xFFFFF7E6);

  // Rủi ro Cao (>= 60% threshold default)
  static const Color riskHigh = Color(0xFFDC2626);
  static const Color riskHighBg = Color(0xFFFEF2F2);

  // ── 5. ThemeData Chuẩn Material 3 ──────────────────────────────────────────
  static ThemeData get lightTheme {
    final baseTextTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
    ).textTheme.apply(
          fontFamily: fontFamily,
          bodyColor: headingNavy,
          displayColor: headingNavy,
        );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      fontFamilyFallback: const ['Roboto', 'sans-serif'],
      textTheme: baseTextTheme,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryGreen,
        primary: primaryGreen,
        secondary: accentGold,
        surface: surfaceWhite,
        error: riskHigh,
      ),
      scaffoldBackgroundColor: backgroundLight,

      // Cấu hình AppBar phong cách ngân hàng sang trọng
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),

      // Thẻ Card phẳng với viền mỏng và đổ bóng tinh tế
      cardTheme: CardThemeData(
        color: surfaceWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0.8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: cardBorder, width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
      ),

      // Trường nhập liệu chuẩn Banking Input
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryGreen, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: riskHigh, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: riskHigh, width: 1.8),
        ),
        labelStyle: const TextStyle(fontFamily: fontFamily, color: bodyText, fontSize: 13.5),
        floatingLabelStyle: const TextStyle(
          fontFamily: fontFamily,
          color: primaryGreen,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: const TextStyle(fontFamily: fontFamily, color: textMuted, fontSize: 13.5),
        helperStyle: const TextStyle(fontFamily: fontFamily, fontSize: 11.5, color: bodyText),
        helperMaxLines: 2,
        errorStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 11.5,
          color: riskHigh,
          fontWeight: FontWeight.w500,
        ),
        errorMaxLines: 2,
      ),

      // Nút bấm chính phong cách ngân hàng số (vùng chạm tối thiểu 48dp)
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          elevation: 1.5,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ),

      // Nút bấm thứ cấp viền mỏng (vùng chạm tối thiểu 48dp)
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryGreen,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: primaryGreen, width: 1.3),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
        ),
      ),

      // Chip chức năng
      chipTheme: ChipThemeData(
        backgroundColor: backgroundLight,
        selectedColor: primaryLight,
        labelStyle: const TextStyle(
          fontFamily: fontFamily,
          color: headingNavy,
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: cardBorder),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: surfaceWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
