import 'package:material_ui/material_ui.dart';

/// هوية مركز تفسير البصرية: أخضر زيتوني وذهبي على خلفية كريمية.
/// الألوان مأخوذة من تصاميم المركز المعتمدة، والتباين محسوب وفق WCAG AA (4.5:1 فأكثر للنص).
abstract final class BrandColors {
  /// الأخضر الزيتوني: الأزرار والعناوين الرئيسة (5.23:1 مع الأبيض).
  static const olive = Color(0xFF617335);

  /// الأخضر الداكن: النص الأساسي (7.05:1 مع الخلفية).
  static const deepGreen = Color(0xFF4A5624);

  /// زيتوني أغمق للبطاقات المميزة والرؤوس.
  static const oliveDark = Color(0xFF3F4B26);

  /// الذهبي: اللمسات والعناوين الثانوية.
  static const gold = Color(0xFFA58646);

  /// ذهبي أفتح للنقاط والشارات على الخلفيات الداكنة.
  static const goldBright = Color(0xFFD4A94A);

  /// النص الثانوي (6.06:1 مع الخلفية) بدل الرمادي الباهت.
  static const muted = Color(0xFF5A5C50);

  /// الكريمي: خلفية الشاشات.
  static const cream = Color(0xFFF7F1E5);

  /// كريمي أفتح للبطاقات الهادئة.
  static const paper = Color(0xFFFAF6EB);

  /// سطح البطاقات والخيارات.
  static const card = Color(0xFFFFFFFF);

  /// حدود الخيارات العادية.
  static const border = Color(0xFFD9D6C6);

  /// الإجابة الصحيحة: خلفية مع نص أبيض (5.13:1).
  static const correct = Color(0xFF2E7D32);

  /// الإجابة الخاطئة: خلفية مع نص أبيض (5.44:1).
  static const wrong = Color(0xFFC0392B);

  /// تحذير الوقت.
  static const warning = Color(0xFFD9822B);

  /// خلفية بطاقة الإجابة الصحيحة.
  static const correctTint = Color(0xFFE6EBD6);

  /// خلفية بطاقة الإجابة غير الصحيحة.
  static const wrongTint = Color(0xFFF8E3E0);
}

/// خط التطبيق (مضمَّن في assets/fonts).
const brandFontFamily = 'Tajawal';

/// أقصى عرض للمحتوى: يمنع تمدد الشاشة على الكمبيوتر.
const readableWidth = 720.0;

/// أقل ارتفاع لأي هدف لمس.
const minTouch = 48.0;

ThemeData buildBrandTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: BrandColors.olive,
    primary: BrandColors.olive,
    onPrimary: Colors.white,
    secondary: BrandColors.gold,
    onSecondary: Colors.white,
    surface: BrandColors.cream,
    onSurface: BrandColors.deepGreen,
    onSurfaceVariant: BrandColors.muted,
    error: BrandColors.wrong,
    outline: BrandColors.border,
  );
  final base = ThemeData(colorScheme: scheme, fontFamily: brandFontFamily);
  const ink = BrandColors.deepGreen;
  final text = base.textTheme
      .copyWith(
        displaySmall: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700, height: 1.2),
        headlineMedium: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.3, color: BrandColors.olive),
        headlineSmall: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.4),
        titleLarge: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.6),
        titleMedium: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.5),
        titleSmall: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, height: 1.5, color: BrandColors.gold),
        bodyLarge: const TextStyle(fontSize: 16, height: 1.7),
        bodyMedium: const TextStyle(fontSize: 15, height: 1.7),
        bodySmall: const TextStyle(fontSize: 13, height: 1.5, color: BrandColors.muted),
        labelLarge: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        labelMedium: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: BrandColors.muted),
        labelSmall: const TextStyle(fontSize: 12, height: 1.5, color: BrandColors.muted),
      )
      .apply(fontFamily: brandFontFamily, bodyColor: ink, displayColor: ink);
  // apply() يوحّد اللون، فنعيد ألوان العناوين المميزة.
  final textTheme = text.copyWith(
    headlineMedium: text.headlineMedium?.copyWith(color: BrandColors.olive),
    titleSmall: text.titleSmall?.copyWith(color: BrandColors.gold),
    bodySmall: text.bodySmall?.copyWith(color: BrandColors.muted),
    labelMedium: text.labelMedium?.copyWith(color: BrandColors.muted),
    labelSmall: text.labelSmall?.copyWith(color: BrandColors.muted),
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  return base.copyWith(
    scaffoldBackgroundColor: BrandColors.cream,
    textTheme: textTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: BrandColors.cream,
      foregroundColor: BrandColors.deepGreen,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: brandFontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: BrandColors.deepGreen),
    ),
    cardTheme: CardThemeData(
      color: BrandColors.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: BrandColors.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: BrandColors.olive,
        foregroundColor: Colors.white,
        minimumSize: const Size(minTouch, minTouch + 4),
        shape: shape,
        textStyle: const TextStyle(fontFamily: brandFontFamily, fontSize: 17, fontWeight: FontWeight.w700),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: BrandColors.olive,
        minimumSize: const Size(minTouch, minTouch + 4),
        side: const BorderSide(color: BrandColors.olive, width: 1.4),
        shape: shape,
        textStyle: const TextStyle(fontFamily: brandFontFamily, fontSize: 16, fontWeight: FontWeight.w700),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: BrandColors.olive,
        minimumSize: const Size(minTouch, minTouch),
        textStyle: const TextStyle(fontFamily: brandFontFamily, fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: BrandColors.card,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: BrandColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: BrandColors.olive, width: 1.6),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: BrandColors.card,
      selectedColor: BrandColors.olive,
      showCheckmark: false,
      side: const BorderSide(color: BrandColors.border),
      labelStyle: const TextStyle(fontFamily: brandFontFamily, fontSize: 14, color: BrandColors.deepGreen),
      secondaryLabelStyle: const TextStyle(fontFamily: brandFontFamily, fontSize: 14, color: Colors.white),
      shape: const StadiumBorder(),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(minTouch, minTouch)),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? BrandColors.olive : BrandColors.card),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : BrandColors.deepGreen),
      ),
    ),
    dividerTheme: const DividerThemeData(color: BrandColors.border, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: BrandColors.olive),
  );
}

/// يحصر المحتوى في عرض مقروء ويوسّطه على الشاشات الكبيرة.
///
/// [shrinkHeight]: يأخذ ارتفاع محتواه فقط (للأشرطة السفلية) بدل ملء المساحة.
class Readable extends StatelessWidget {
  const Readable({super.key, required this.child, this.maxWidth = readableWidth, this.shrinkHeight = false});
  final Widget child;
  final double maxWidth;
  final bool shrinkHeight;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    heightFactor: shrinkHeight ? 1 : null,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// أيقونة لكل تصنيف.
const categoryIcons = <int, IconData>{
  1: Icons.menu_book,
  2: Icons.translate,
  3: Icons.auto_stories,
  4: Icons.mosque,
  5: Icons.balance,
  6: Icons.history_edu,
};

/// شعار مبسّط: نجمة ثمانية في دائرة، يُرسم بلا ملفات صور.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 56, this.color = BrandColors.olive});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _StarPainter(color)),
  );
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.05;
    // مربعان متداخلان يكوّنان النجمة الثمانية.
    for (final angle in [0.0, 0.7853981633974483]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle);
      final s = r * 0.62;
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: s * 2, height: s * 2), paint);
      canvas.restore();
    }
    canvas.drawCircle(c, r * 0.28, Paint()..color = color);
    canvas.drawCircle(c, r * 0.95, paint..strokeWidth = size.width * 0.03);
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}
