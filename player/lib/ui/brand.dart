import 'package:material_ui/material_ui.dart';

import 'appearance.dart';

export 'appearance.dart' show AppSettings;

/// ألوان الواجهة: تأتي من لوحة اللاعب المختارة (الافتراضية هوية مركز تفسير: زيتوني وذهبي على كريمي)،
/// والتباين محسوب وفق WCAG AA. الأسماء القديمة باقية لتعني الدور لا اللون الحرفي.
abstract final class BrandColors {
  static Palette get _p => AppSettings.instance.palette;

  /// اللون الأساسي: الأزرار والعناوين الرئيسة.
  static Color get olive => _p.primary;

  /// النص الأساسي.
  static Color get deepGreen => _p.text;

  /// الأساسي الداكن للبطاقات المميزة والرؤوس (نصها أبيض).
  static Color get oliveDark => _p.primaryDark;

  /// الذهبي: اللمسات والعناوين الثانوية.
  static Color get gold => _p.gold;

  /// ذهبي أفتح للنقاط والشارات على الخلفيات الداكنة.
  static Color get goldBright => _p.goldBright;

  /// النص الثانوي.
  static Color get muted => _p.muted;

  /// خلفية الشاشات.
  static Color get cream => _p.background;

  /// خلفية البطاقات الهادئة.
  static Color get paper => _p.paper;

  /// سطح البطاقات والخيارات.
  static Color get card => _p.card;

  /// حدود الخيارات العادية.
  static Color get border => _p.border;

  /// خلفية ذهبية فاتحة للشارات والتنبيهات.
  static Color get goldTint => _p.goldTint;

  /// الإجابة الصحيحة: خلفية مع نص أبيض (5.13:1).
  static const correct = Color(0xFF2E7D32);

  /// الإجابة الخاطئة: خلفية مع نص أبيض (5.44:1).
  static const wrong = Color(0xFFC0392B);

  /// تحذير الوقت.
  static const warning = Color(0xFFD9822B);

  /// خلفية فاتحة من اللون الأساسي.
  static Color get correctTint => _p.tint;

  /// خلفية بطاقة الإجابة غير الصحيحة.
  static Color get wrongTint => _p.wrongTint;
}

/// خط الواجهة الذي اختاره اللاعب (مضمَّن في assets/fonts).
String get brandFontFamily => AppSettings.instance.fontFamily;

/// رابط اللعبة الذي يُرفق بالمشاركة.
const shareUrl = 'https://ehabhamdy5.github.io/quran-quiz/';

/// أقصى عرض للمحتوى: يمنع تمدد الشاشة على الكمبيوتر.
const readableWidth = 720.0;

/// أقل ارتفاع لأي هدف لمس.
const minTouch = 48.0;

ThemeData buildBrandTheme() {
  final scheme = ColorScheme.fromSeed(
    brightness: AppSettings.instance.dark ? Brightness.dark : Brightness.light,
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
  // كثافة قياسية على كل الأجهزة: على الويب في الحاسوب تصير الكثافة الافتراضية «مضغوطة» فتنزل أهداف اللمس إلى 40.
  // وخط أميري احتياطي للرموز التي لا يحملها خط الواجهة، مثل ﷺ.
  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: brandFontFamily,
    fontFamilyFallback: const ['Amiri'],
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
  final ink = BrandColors.deepGreen;
  final text = base.textTheme
      .copyWith(
        displaySmall: TextStyle(fontSize: 40, fontWeight: FontWeight.w700, height: 1.2),
        headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.3, color: BrandColors.olive),
        headlineSmall: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.4),
        titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.6),
        titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.5),
        titleSmall: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, height: 1.5, color: BrandColors.gold),
        bodyLarge: TextStyle(fontSize: 16, height: 1.7),
        bodyMedium: TextStyle(fontSize: 15, height: 1.7),
        // النصوص الثانوية: 14 و13 بدل 13 و12، بلون أغمق (تباين 7:1 تقريبًا على الخلفية الكريمية).
        bodySmall: TextStyle(fontSize: 14, height: 1.55, color: BrandColors.muted),
        labelLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        labelMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: BrandColors.muted),
        labelSmall: TextStyle(fontSize: 13, height: 1.5, color: BrandColors.muted),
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
    appBarTheme: AppBarTheme(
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
        side: BorderSide(color: BrandColors.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: BrandColors.olive,
        foregroundColor: Colors.white,
        minimumSize: Size(minTouch, minTouch + 4),
        shape: shape,
        textStyle: TextStyle(fontFamily: brandFontFamily, fontSize: 17, fontWeight: FontWeight.w700),
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: BrandColors.olive,
        minimumSize: Size(minTouch, minTouch + 4),
        side: BorderSide(color: BrandColors.olive, width: 1.4),
        shape: shape,
        textStyle: TextStyle(fontFamily: brandFontFamily, fontSize: 16, fontWeight: FontWeight.w700),
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(minTouch, minTouch), visualDensity: VisualDensity.standard),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: BrandColors.olive,
        minimumSize: Size(minTouch, minTouch),
        textStyle: TextStyle(fontFamily: brandFontFamily, fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: BrandColors.card,
      hintStyle: TextStyle(fontFamily: brandFontFamily, fontSize: 15, color: BrandColors.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: BrandColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: BrandColors.olive, width: 1.6),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: BrandColors.card,
      selectedColor: BrandColors.olive,
      showCheckmark: false,
      side: BorderSide(color: BrandColors.border),
      labelStyle: TextStyle(fontFamily: brandFontFamily, fontSize: 14, color: BrandColors.deepGreen),
      secondaryLabelStyle: TextStyle(fontFamily: brandFontFamily, fontSize: 14, color: Colors.white),
      shape: StadiumBorder(),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(minTouch, minTouch)),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? BrandColors.olive : BrandColors.card),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : BrandColors.deepGreen),
      ),
    ),
    dividerTheme: DividerThemeData(color: BrandColors.border, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: BrandColors.olive),
  );
}

/// حقل نص بتسمية فوقه خارج الإطار، فلا تقطع التسميةُ إطارَ الحقل كما في التسمية العائمة.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.field});
  final String label;
  final Widget field;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Padding(
        padding: const EdgeInsetsDirectional.only(start: 4, bottom: 6),
        child: Text(label, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: BrandColors.deepGreen)),
      ),
      field,
    ],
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
  7: Icons.record_voice_over,
  8: Icons.spellcheck,
};

/// شعار مبسّط: نجمة ثمانية في دائرة، يُرسم بلا ملفات صور.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 56, this.color});
  final double size;

  /// اللون الأساسي للوحة إن لم يُحدَّد.
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _StarPainter(color ?? BrandColors.olive)),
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
