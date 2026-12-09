import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import 'brand.dart';

/// خط المصحف للآيات المؤطّرة.
const quranFrameFont = 'AmiriQuran';

/// سؤال فُصلت آيته عن نصه ليُعرض كلٌّ في مكانه.
class AyahSplit {
  const AyahSplit({required this.question, this.ayah});

  /// نص السؤال بلا الآية (أو النص كاملًا إن لم تُفصل).
  final String question;

  /// الآية بقوسيها ﴿ ﴾، أو null.
  final String? ayah;
}

final _ayahPattern = RegExp(r'﴿[^﴾]*﴾');
final _tailPunct = RegExp(r'^[\s؟?.!:،؛]*$');
final _qalaTaala = RegExp(r'^\s*(و?قال)\s+(الله\s+)?تعالى\s*[:：]?\s*$');

/// يفصل الآية عن السؤال حين يكون ذلك آمنًا لغويًّا:
/// - الآية في آخر السؤال: «ما معنى «الصمد» في قوله تعالى: ﴿الله الصمد﴾؟» ← السؤال «... في قوله تعالى؟».
/// - السؤال يبدأ بـ«قال تعالى: ﴿...﴾.» ثم يأتي السؤال.
/// وفي غير ذلك تبقى الآية في موضعها من الجملة.
AyahSplit splitAyah(String prompt) {
  final matches = _ayahPattern.allMatches(prompt).toList();
  if (matches.length != 1) return AyahSplit(question: prompt);
  final m = matches.single;
  final before = prompt.substring(0, m.start);
  final after = prompt.substring(m.end);
  if (_tailPunct.hasMatch(after) && before.trim().length >= 4) {
    var q = before.trimRight();
    while (q.endsWith(':') || q.endsWith('：') || q.endsWith('،')) {
      q = q.substring(0, q.length - 1).trimRight();
    }
    final end = after.contains('؟') || after.contains('?') ? '؟' : (after.contains('.') ? '.' : '');
    return AyahSplit(question: '$q$end', ayah: m.group(0));
  }
  if (_qalaTaala.hasMatch(before)) {
    final q = after.replaceFirst(RegExp(r'^[\s.:،]+'), '').trim();
    if (q.length >= 4) return AyahSplit(question: q, ayah: m.group(0));
  }
  return AyahSplit(question: prompt);
}

/// الآية في إطار مزخرف بحدّ ذهبي مزدوج وزوايا نجمية، وتحتها موضعها.
class AyahFrame extends StatelessWidget {
  const AyahFrame({super.key, required this.ayah, this.surah, this.ayahNumber, this.compact = false});
  final String ayah;
  final int? surah;
  final int? ayahNumber;

  /// بعد الإجابة يصغر الإطار ليفسح للفائدة.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final name = surahName(surah);
    final where = name == null ? null : (ayahNumber == null ? 'سورة $name' : '$name: $ayahNumber');
    return Semantics(
      label: 'الآية: $ayah${where == null ? '' : '، $where'}',
      excludeSemantics: true,
      child: CustomPaint(
        painter: _FramePainter(gold: BrandColors.gold, fill: BrandColors.card),
        child: Padding(
          padding: EdgeInsets.fromLTRB(22, compact ? 14 : 20, 22, compact ? 10 : 14),
          child: Column(
            children: [
              Text(
                ayah,
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: quranFrameFont, fontSize: compact ? 21 : 25, height: 1.9, color: BrandColors.oliveDark),
              ),
              if (where != null) ...[
                SizedBox(height: compact ? 2 : 6),
                Text(
                  where,
                  style: TextStyle(fontFamily: brandFontFamily, fontSize: 12.5, color: BrandColors.muted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter({required this.gold, required this.fill});
  final Color gold;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18));
    canvas.drawRRect(outer, Paint()..color = fill);
    final stroke = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(outer.deflate(1), stroke..strokeWidth = 2);
    canvas.drawRRect(outer.deflate(6), stroke..strokeWidth = 0.9);
    // زوايا: نجمة ثمانية صغيرة في كل زاوية.
    const inset = 6.0;
    for (final c in [
      const Offset(inset, inset),
      Offset(size.width - inset, inset),
      Offset(inset, size.height - inset),
      Offset(size.width - inset, size.height - inset),
    ]) {
      canvas.drawCircle(c, 6.5, Paint()..color = fill);
      drawStar(canvas, c, 5.5, Paint()..color = gold);
    }
    // زخرفة خفيفة في منتصف الحدين الأعلى والأسفل.
    for (final y in [1.0, size.height - 1]) {
      final c = Offset(size.width / 2, y);
      canvas.drawCircle(c, 5, Paint()..color = fill);
      drawStar(canvas, c, 4, Paint()..color = gold);
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.gold != gold || old.fill != fill;
}

/// نجمة ثمانية مصمتة (مربعان متداخلان).
void drawStar(Canvas canvas, Offset c, double r, Paint paint) {
  final path = Path();
  for (var i = 0; i < 16; i++) {
    final radius = i.isEven ? r : r * 0.62;
    final a = -math.pi / 2 + i * math.pi / 8;
    final p = c + Offset(math.cos(a) * radius, math.sin(a) * radius);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  path.close();
  canvas.drawPath(path, paint);
}

/// حلقة الوقت: زيتونية، ثم كهرمانية عند 7 ثوانٍ، ثم حمراء نابضة عند 3.
class TimerRing extends StatelessWidget {
  const TimerRing({super.key, required this.remaining, required this.total, this.size = 56});
  final double remaining;
  final double total;
  final double size;

  @override
  Widget build(BuildContext context) {
    final seconds = remaining.ceil();
    final color = seconds <= 3 ? BrandColors.wrong : (seconds <= 7 ? BrandColors.warning : BrandColors.olive);
    final ring = SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(value: total == 0 ? 0 : (remaining / total).clamp(0, 1), color: color, track: BrandColors.border),
        child: Center(
          child: Text(
            '$seconds',
            style: TextStyle(fontFamily: brandFontFamily, fontSize: size * 0.36, fontWeight: FontWeight.w700, color: color, height: 1),
          ),
        ),
      ),
    );
    return Semantics(
      label: 'بقي $seconds ثانية',
      excludeSemantics: true,
      child: seconds <= 3 && seconds > 0
          ? TweenAnimationBuilder<double>(
              key: ValueKey(seconds),
              tween: Tween(begin: 1.14, end: 1),
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOut,
              builder: (_, s, child) => Transform.scale(scale: s, child: child),
              child: ring,
            )
          : ring,
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.color, required this.track});
  final double value;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * 0.1;
    final rect = (Offset.zero & size).deflate(w / 2);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = w,
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      -math.pi * 2 * value,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}

/// لون مميز لكل تصنيف، متناسق مع الهوية.
Color categoryAccent(int? id) => switch (id) {
  1 => const Color(0xFF617335),
  2 => const Color(0xFF3E7C74),
  3 => const Color(0xFF9A6B2F),
  4 => const Color(0xFF4F6B3A),
  5 => const Color(0xFF6B5B95),
  6 => const Color(0xFFA0522D),
  7 => const Color(0xFF2F6E8E),
  8 => const Color(0xFFB08A1E),
  _ => BrandColors.olive,
};

/// شارة التصنيف أعلى شاشة السؤال.
class CategoryChip extends StatelessWidget {
  const CategoryChip({super.key, required this.label, this.categoryId, this.icon});
  final String label;
  final int? categoryId;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final accent = categoryAccent(categoryId);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 4, 14, 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: accent,
            child: Icon(icon ?? categoryIcons[categoryId] ?? Icons.auto_awesome, size: 17, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontFamily: brandFontFamily, fontWeight: FontWeight.w700, fontSize: 15, color: BrandColors.deepGreen),
            ),
          ),
        ],
      ),
    );
  }
}

/// ميدالية التصنيف: نجمة ثمانية بلون التصنيف وفي وسطها أيقونته.
class CategoryMedallion extends StatelessWidget {
  const CategoryMedallion({super.key, required this.categoryId, this.size = 56, this.icon, this.muted = false});
  final int? categoryId;
  final double size;
  final IconData? icon;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final accent = muted ? BrandColors.muted : categoryAccent(categoryId);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _MedallionPainter(accent),
        child: Center(
          child: Icon(icon ?? categoryIcons[categoryId] ?? Icons.shuffle, color: Colors.white, size: size * 0.4),
        ),
      ),
    );
  }
}

class _MedallionPainter extends CustomPainter {
  _MedallionPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    drawStar(canvas, c, r, Paint()..color = color.withValues(alpha: 0.22));
    canvas.drawCircle(c, r * 0.7, Paint()..color = color);
    canvas.drawCircle(
      c,
      r * 0.6,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_MedallionPainter old) => old.color != color;
}

/// درجات الميدالية.
enum MedalTier { gold, silver, bronze, none }

MedalTier medalFor(int correct, int total) {
  if (total == 0) return MedalTier.none;
  final r = correct / total;
  if (r >= 0.9) return MedalTier.gold;
  if (r >= 0.7) return MedalTier.silver;
  if (r >= 0.5) return MedalTier.bronze;
  return MedalTier.none;
}

(Color, Color) medalColors(MedalTier t) => switch (t) {
  MedalTier.gold => (const Color(0xFFC9A227), const Color(0xFFF3DC7A)),
  MedalTier.silver => (const Color(0xFF8E9AA6), const Color(0xFFE3E8EC)),
  MedalTier.bronze => (const Color(0xFFA9652F), const Color(0xFFE7B07D)),
  MedalTier.none => (const Color(0xFF9AA58A), const Color(0xFFE6E9DD)),
};

/// ميدالية مرسومة: شريطان ودائرة بحافة نجمية، وفي وسطها أيقونة أو نص.
class Medal extends StatelessWidget {
  const Medal({super.key, required this.tier, this.size = 120, this.icon, this.child, this.locked = false});
  final MedalTier tier;
  final double size;
  final IconData? icon;
  final Widget? child;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final (dark, light) = locked ? (const Color(0xFFB9B9B1), const Color(0xFFEDEDE8)) : medalColors(tier);
    return SizedBox(
      width: size,
      height: size * 1.18,
      child: CustomPaint(
        painter: _MedalPainter(dark: dark, light: light, ribbon: locked ? const Color(0xFFCFCFC8) : BrandColors.olive),
        child: Padding(
          padding: EdgeInsets.only(top: size * 0.18 + size * 0.15),
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox.square(
              dimension: size * 0.7,
              child: Center(
                child: child ?? Icon(locked ? Icons.lock : icon, color: Colors.white, size: size * 0.32),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MedalPainter extends CustomPainter {
  _MedalPainter({required this.dark, required this.light, required this.ribbon});
  final Color dark;
  final Color light;
  final Color ribbon;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final top = w * 0.18;
    // الشريطان.
    final rp = Paint()..color = ribbon;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.28, 0)
        ..lineTo(w * 0.46, 0)
        ..lineTo(w * 0.58, top + w * 0.2)
        ..lineTo(w * 0.4, top + w * 0.2)
        ..close(),
      rp,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.72, 0)
        ..lineTo(w * 0.54, 0)
        ..lineTo(w * 0.42, top + w * 0.2)
        ..lineTo(w * 0.6, top + w * 0.2)
        ..close(),
      Paint()..color = Color.lerp(ribbon, Colors.black, 0.18)!,
    );
    final c = Offset(w / 2, top + w * 0.5);
    drawStar(canvas, c, w * 0.5, Paint()..color = dark);
    canvas.drawCircle(c, w * 0.38, Paint()..color = light);
    canvas.drawCircle(c, w * 0.33, Paint()..color = dark);
  }

  @override
  bool shouldRepaint(_MedalPainter old) => old.dark != dark || old.ribbon != ribbon;
}

/// قصاصات احتفال تتساقط مرة واحدة (للجولة الممتازة).
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key, this.pieces = 70});
  final int pieces;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..forward();
  late final _bits = List.generate(widget.pieces, (i) {
    final r = math.Random(i * 7919);
    return (r.nextDouble(), r.nextDouble() * 0.35, r.nextDouble() * 2 - 1, r.nextInt(4));
  });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _c,
      builder: (_, _) =>
          _c.isCompleted ? const SizedBox.shrink() : CustomPaint(size: Size.infinite, painter: _ConfettiPainter(_c.value, _bits)),
    ),
  );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, this.bits);
  final double t;
  final List<(double, double, double, int)> bits;

  static const _colors = [Color(0xFFC9A227), Color(0xFF617335), Color(0xFF2E7D4F), Color(0xFFE7B07D)];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (x, delay, drift, color) in bits) {
      final p = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (p == 0) continue;
      final dx = x * size.width + drift * 40 * p;
      final dy = -20 + p * (size.height * 0.9);
      final paint = Paint()..color = _colors[color].withValues(alpha: 1 - p * 0.6);
      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(p * 8 * drift);
      canvas.drawRect(const Rect.fromLTWH(-4, -2, 8, 4), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// نقاط تطفو صاعدة ثم تختفي، بعد الإجابة الصحيحة.
class FloatingPoints extends StatelessWidget {
  const FloatingPoints({super.key, required this.points});
  final int points;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: t < 0.7 ? 1 : (1 - (t - 0.7) / 0.3),
        child: Transform.translate(
          offset: Offset(0, 26 - 46 * t),
          child: Transform.scale(scale: 0.8 + 0.4 * math.min(t * 3, 1), child: child),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: const Color(0xFFC9A227), borderRadius: BorderRadius.circular(14)),
        child: Text(
          '+$points',
          style: TextStyle(fontFamily: brandFontFamily, fontWeight: FontWeight.w800, fontSize: 16, color: Colors.white),
        ),
      ),
    ),
  );
}

/// يدخل من أعلى بانزلاق قصير وتلاشٍ (250 مللي ثانية).
class SlideIn extends StatelessWidget {
  const SlideIn({super.key, required this.child, this.from = -0.4});
  final Widget child;
  final double from;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 280),
    curve: Curves.easeOutCubic,
    builder: (_, t, c) => Opacity(
      opacity: t,
      child: FractionalTranslation(translation: Offset(0, from * (1 - t)), child: c),
    ),
    child: child,
  );
}

// ---------- المواسم الهجرية (للبطاقة الرئيسية) ----------

/// تاريخ هجري تقريبي بالحساب الجدولي (±يوم)، يكفي لاختيار موسم البطاقة.
({int year, int month, int day}) hijriOf(DateTime date) {
  final d = DateTime.utc(date.year, date.month, date.day);
  final jd = (d.millisecondsSinceEpoch / 86400000).floor() + 2440588;
  final l0 = jd - 1948440 + 10632;
  final n = ((l0 - 1) / 10631).floor();
  final l1 = l0 - 10631 * n + 354;
  final j = ((10985 - l1) / 5316).floor() * ((50 * l1) / 17719).floor() + (l1 / 5670).floor() * ((43 * l1) / 15238).floor();
  final l2 = l1 - ((30 - j) / 15).floor() * ((17719 * j) / 50).floor() - (j / 16).floor() * ((15238 * j) / 43).floor() + 29;
  final month = ((24 * l2) / 709).floor();
  final day = l2 - ((709 * month) / 24).floor();
  final year = 30 * n + j - 30;
  return (year: year, month: month, day: day);
}

/// موسم اليوم: عنوان قصير وآية مناسبة.
({String title, String line})? seasonOf(DateTime now) {
  final h = hijriOf(now);
  if (h.month == 9) return (title: 'رمضان مبارك', line: '﴿شهر رمضان الذي أنزل فيه القرآن﴾');
  if (h.month == 12 && h.day <= 13) return (title: 'أيام العشر والحج', line: '﴿وأذن في الناس بالحج﴾');
  if (h.month == 1 && h.day <= 10) return (title: 'عام هجري جديد', line: '﴿إن عدة الشهور عند الله اثنا عشر شهرا﴾');
  if (h.month == 10 && h.day <= 3) return (title: 'عيد مبارك', line: '﴿ولتكملوا العدة ولتكبروا الله على ما هداكم﴾');
  if (now.weekday == DateTime.friday) return (title: 'جمعة مباركة', line: '﴿فاسعوا إلى ذكر الله﴾');
  return null;
}
