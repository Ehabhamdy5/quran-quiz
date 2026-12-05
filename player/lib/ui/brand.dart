import 'package:material_ui/material_ui.dart';

/// هوية مركز تفسير البصرية: أخضر زيتوني وذهبي على خلفية كريمية.
/// الألوان مأخوذة من تصاميم المركز المعتمدة.
abstract final class BrandColors {
  /// الأخضر الزيتوني: الأزرار والعناوين الرئيسة.
  static const olive = Color(0xFF617335);

  /// الأخضر الداكن: النصوص.
  static const deepGreen = Color(0xFF4A5624);

  /// الذهبي: العناوين الثانوية واللمسات.
  static const gold = Color(0xFFA58646);

  /// الكريمي: خلفية الشاشات.
  static const cream = Color(0xFFF7F1E5);

  /// كريمي أفتح: البطاقات.
  static const paper = Color(0xFFFAF6EB);

  /// خلفية بطاقة الإجابة الصحيحة.
  static const correctTint = Color(0xFFE6EBD6);

  /// خلفية بطاقة الإجابة غير الصحيحة.
  static const wrongTint = Color(0xFFF4E4DA);
}

/// خط التطبيق (مضمَّن في assets/fonts).
const brandFontFamily = 'Tajawal';

ThemeData buildBrandTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: BrandColors.olive,
    primary: BrandColors.olive,
    onPrimary: Colors.white,
    secondary: BrandColors.gold,
    onSecondary: Colors.white,
    surface: BrandColors.cream,
    onSurface: BrandColors.deepGreen,
  );
  final base = ThemeData(colorScheme: scheme, fontFamily: brandFontFamily);
  return base.copyWith(
    scaffoldBackgroundColor: BrandColors.cream,
    textTheme: base.textTheme.copyWith(
      headlineMedium: base.textTheme.headlineMedium?.copyWith(color: BrandColors.olive, fontWeight: FontWeight.w700),
      titleLarge: base.textTheme.titleLarge?.copyWith(color: BrandColors.deepGreen, fontWeight: FontWeight.w700),
      titleSmall: base.textTheme.titleSmall?.copyWith(color: BrandColors.gold, fontWeight: FontWeight.w700),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: BrandColors.olive,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
    ),
  );
}
