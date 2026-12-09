import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'ornaments.dart';

/// هوية شاشة السؤال: قوس أخضر مزخرف بفوانيس، وشريط علوي بشعار، وإطار للسؤال، وخيارات مشطوفة الطرفين.

/// النحاسي: حدود الخيارات واختيار اللاعب.
const copper = Color(0xFFC27A47);
const copperLight = Color(0xFFD99A68);

/// نجمة خماسية مصمتة.
void drawFivePointStar(Canvas canvas, Offset c, double r, Paint paint) {
  final path = Path();
  for (var i = 0; i < 10; i++) {
    final radius = i.isEven ? r : r * 0.45;
    final a = -math.pi / 2 + i * math.pi / 5;
    final p = c + Offset(math.cos(a) * radius, math.sin(a) * radius);
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  canvas.drawPath(path..close(), paint);
}

/// خلفية الجولة: شريط أخضر بزخرفة هندسية، وقوس ذهبي، وفانوسان معلّقان، ونجوم باهتة.
class RoundBackdrop extends StatelessWidget {
  const RoundBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BackdropPainter(green: BrandColors.oliveDark, gold: BrandColors.gold, bg: BrandColors.cream),
    child: child,
  );
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter({required this.green, required this.gold, required this.bg});
  final Color green;
  final Color gold;
  final Color bg;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    // نجوم باهتة على كامل الخلفية.
    final faint = Paint()..color = green.withValues(alpha: 0.045);
    for (var y = 0.0; y < size.height + 70; y += 70) {
      for (var x = 0.0; x < w + 70; x += 70) {
        drawStar(canvas, Offset(x + ((y / 70).round().isOdd ? 35 : 0), y), 15, faint);
      }
    }
    // الشريط العلوي الأخضر بزخرفته، ينتهي بقوس.
    const band = 100.0;
    final arch = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, band + 40)
      ..quadraticBezierTo(w, band, w - 40, band)
      ..lineTo(w * 0.62, band)
      ..quadraticBezierTo(w * 0.5, band - 22, w * 0.38, band)
      ..lineTo(40, band)
      ..quadraticBezierTo(0, band, 0, band + 40)
      ..close();
    canvas.drawPath(
      arch,
      Paint()
        ..shader = LinearGradient(
          colors: [Color.lerp(green, Colors.white, 0.08)!, green],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Offset.zero & Size(w, band + 40)),
    );
    canvas.save();
    canvas.clipPath(arch);
    final lines = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var y = 0.0; y < band + 50; y += 34) {
      for (var x = 0.0; x < w + 34; x += 34) {
        for (final a in const [0.0, math.pi / 4]) {
          canvas.save();
          canvas.translate(x, y);
          canvas.rotate(a);
          canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: 16, height: 16), lines);
          canvas.restore();
        }
      }
    }
    canvas.restore();
    canvas.drawPath(
      arch,
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // فانوسان على الجانبين.
    if (w >= 340) {
      _lantern(canvas, Offset(20, band + 8), 14);
      _lantern(canvas, Offset(w - 20, band + 8), 22);
    }
  }

  void _lantern(Canvas canvas, Offset top, double chain) {
    final p = Paint()
      ..color = gold
      ..strokeWidth = 1.4;
    canvas.drawLine(top, top + Offset(0, chain), p);
    final c = top + Offset(0, chain);
    final body = Path()
      ..moveTo(c.dx - 6, c.dy + 6)
      ..lineTo(c.dx + 6, c.dy + 6)
      ..lineTo(c.dx + 11, c.dy + 16)
      ..lineTo(c.dx + 9, c.dy + 38)
      ..lineTo(c.dx - 9, c.dy + 38)
      ..lineTo(c.dx - 11, c.dy + 16)
      ..close();
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - 7, c.dy + 6)
        ..lineTo(c.dx, c.dy - 2)
        ..lineTo(c.dx + 7, c.dy + 6)
        ..close(),
      Paint()..color = gold,
    );
    canvas.drawPath(body, Paint()..color = const Color(0xFFFFF1C9));
    canvas.drawCircle(c + const Offset(0, 23), 9, Paint()..color = const Color(0x55FFC94D));
    canvas.drawPath(
      body,
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawLine(c + const Offset(0, 8), c + const Offset(0, 37), Paint()..color = gold.withValues(alpha: 0.6));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: c + const Offset(0, 41), width: 16, height: 5), const Radius.circular(2)),
      Paint()..color = gold,
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.green != green || old.gold != gold;
}

/// الشريط العلوي: عدد الأسئلة والتتابع، والشعار في الوسط، والنقاط وصورة اللاعب.
/// شاشات الجوال القصيرة: تصغير طفيف للرأس والإطار والخيارات والعدّاد ليظهر السؤال وخياراته الأربعة كاملة.
bool compactRound(BuildContext context) => MediaQuery.sizeOf(context).height < 900;

class RoundHeader extends StatelessWidget {
  const RoundHeader({
    super.key,
    required this.title,
    required this.score,
    required this.streak,
    required this.avatar,
    required this.onClose,
    this.level,
    this.floating,
  });
  final String title;
  final int score;
  final int streak;
  final Widget avatar;
  final String? level;
  final VoidCallback onClose;

  /// النقاط الطافية بعد الإجابة الصحيحة.
  final Widget? floating;

  @override
  Widget build(BuildContext context) {
    final white = TextStyle(fontFamily: brandFontFamily, color: Colors.white);
    return SizedBox(
      height: compactRound(context) ? 78 : 92,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            top: 14,
            bottom: 10,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [BrandColors.olive, BrandColors.oliveDark],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: BrandColors.gold, width: 2),
                boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'خروج من الجولة',
                  onPressed: onClose,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, color: Colors.white, size: 22),
                ),
                Expanded(
                  flex: 5,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: white.copyWith(fontSize: 14.5, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Semantics(
                        label: 'تتابع $streak',
                        excludeSemantics: true,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.local_fire_department, size: 17, color: streak >= 2 ? const Color(0xFFFFA726) : Colors.white54),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                'تتابع $streak',
                                overflow: TextOverflow.ellipsis,
                                style: white.copyWith(fontSize: 12.5, color: Colors.white70),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                _Emblem(narrow: MediaQuery.sizeOf(context).width < 390),
                Expanded(
                  flex: 4,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Semantics(
                                label: 'نقاطك $score',
                                excludeSemantics: true,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('نقطة', style: white.copyWith(fontSize: 12.5, color: Colors.white70)),
                                    Text(
                                      '$score',
                                      style: white.copyWith(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        color: BrandColors.goldBright,
                                        height: 1.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (floating != null) PositionedDirectional(top: 34, end: -6, child: floating!),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: BrandColors.cream,
                              border: Border.all(color: BrandColors.goldBright, width: 2.5),
                            ),
                            child: avatar,
                          ),
                          if (level != null)
                            PositionedDirectional(
                              bottom: -6,
                              start: -4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(color: BrandColors.goldBright, borderRadius: BorderRadius.circular(10)),
                                child: Text(
                                  level!,
                                  style: TextStyle(
                                    fontFamily: brandFontFamily,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: BrandColors.oliveDark,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 6),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// الشعار في وسط الشريط: شكل مثمّن بحد ذهبي، وفيه اسم اللعبة.
class _Emblem extends StatelessWidget {
  const _Emblem({this.narrow = false});
  final bool narrow;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: narrow ? 90 : 112,
    height: 92,
    child: CustomPaint(
      painter: _EmblemPainter(green: BrandColors.oliveDark, gold: BrandColors.gold),
      child: Center(
        child: Text(
          'اختبر معلوماتك\nالقرآنية',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: brandFontFamily,
            fontSize: 13.5,
            height: 1.25,
            fontWeight: FontWeight.w800,
            color: BrandColors.goldBright,
          ),
        ),
      ),
    ),
  );
}

class _EmblemPainter extends CustomPainter {
  _EmblemPainter({required this.green, required this.gold});
  final Color green;
  final Color gold;

  Path _shape(Rect r) {
    final cx = r.center.dx, cy = r.center.dy, hw = r.width / 2, hh = r.height / 2;
    return Path()
      ..moveTo(cx, cy - hh)
      ..quadraticBezierTo(cx + hw * 0.35, cy - hh * 0.62, cx + hw * 0.8, cy - hh * 0.55)
      ..lineTo(cx + hw, cy)
      ..lineTo(cx + hw * 0.8, cy + hh * 0.55)
      ..quadraticBezierTo(cx + hw * 0.35, cy + hh * 0.62, cx, cy + hh)
      ..quadraticBezierTo(cx - hw * 0.35, cy + hh * 0.62, cx - hw * 0.8, cy + hh * 0.55)
      ..lineTo(cx - hw, cy)
      ..lineTo(cx - hw * 0.8, cy - hh * 0.55)
      ..quadraticBezierTo(cx - hw * 0.35, cy - hh * 0.62, cx, cy - hh)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawShadow(_shape(r), Colors.black, 4, false);
    canvas.drawPath(_shape(r), Paint()..color = green);
    canvas.drawPath(
      _shape(r),
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.drawPath(
      _shape(r.deflate(6)),
      Paint()
        ..color = gold.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    final sp = Paint()..color = gold;
    drawFivePointStar(canvas, Offset(size.width * 0.16, size.height * 0.5), 3, sp);
    drawFivePointStar(canvas, Offset(size.width * 0.84, size.height * 0.5), 3, sp);
  }

  @override
  bool shouldRepaint(_EmblemPainter old) => old.green != green || old.gold != gold;
}

/// شريط تقدّم الجولة: نقطة لكل سؤال، ونجمة عند السؤال الحالي ونجمة في النهاية.
class StarProgress extends StatelessWidget {
  const StarProgress({super.key, required this.total, required this.current});
  final int total;
  final int current;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'السؤال $current من $total',
    excludeSemantics: true,
    child: SizedBox(
      height: 30,
      child: CustomPaint(
        painter: _StarProgressPainter(
          total: total,
          current: current,
          rtl: Directionality.of(context) == TextDirection.rtl,
          fill: BrandColors.olive,
          track: BrandColors.paper,
          border: BrandColors.border,
          gold: const Color(0xFFE6B422),
        ),
      ),
    ),
  );
}

class _StarProgressPainter extends CustomPainter {
  _StarProgressPainter({
    required this.total,
    required this.current,
    required this.rtl,
    required this.fill,
    required this.track,
    required this.border,
    required this.gold,
  });
  final int total;
  final int current;
  final bool rtl;
  final Color fill;
  final Color track;
  final Color border;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 14.0;
    final y = size.height / 2;
    final bar = RRect.fromRectAndRadius(Rect.fromLTRB(pad, y - 7, size.width - pad, y + 7), const Radius.circular(7));
    canvas.drawRRect(bar, Paint()..color = track);
    canvas.drawRRect(
      bar,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke,
    );
    double xAt(double t) => rtl ? size.width - pad - t * (size.width - 2 * pad) : pad + t * (size.width - 2 * pad);
    final t = total <= 1 ? 1.0 : (current - 1) / (total - 1);
    final a = xAt(0), b = xAt(t);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(math.min(a, b) - 0, y - 7, math.max(a, b) + 0.1, y + 7), const Radius.circular(7)),
      Paint()..color = fill,
    );
    for (var i = 1; i < total - 1; i++) {
      final x = xAt(i / (total - 1));
      canvas.drawCircle(Offset(x, y), 3.2, Paint()..color = i < current - 1 ? Colors.white70 : border);
    }
    final starPaint = Paint()..color = gold;
    final ring = Paint()
      ..color = const Color(0xFFB8860B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(Offset(b, y), 12, Paint()..color = const Color(0xFFFFF4CC));
    canvas.drawCircle(Offset(b, y), 12, ring);
    drawFivePointStar(canvas, Offset(b, y), 9, starPaint);
    if (current < total) drawFivePointStar(canvas, Offset(xAt(1), y), 11, starPaint);
  }

  @override
  bool shouldRepaint(_StarProgressPainter old) => old.current != current || old.total != total || old.fill != fill;
}

/// إطار السؤال المزخرف: إطار أخضر بحد ذهبي، ولوحة كريمية بحواف مقوّسة، وشارة التصنيف في أعلاه.
class QuestionFrame extends StatelessWidget {
  const QuestionFrame({super.key, required this.categoryLabel, required this.categoryIcon, required this.child});
  final String categoryLabel;
  final IconData categoryIcon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    alignment: Alignment.topCenter,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: CustomPaint(
          painter: _FramePainter(green: BrandColors.olive, dark: BrandColors.oliveDark, gold: BrandColors.gold, panel: BrandColors.card),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: compactRound(context) ? 104 : 150),
            child: Padding(
              padding: compactRound(context) ? const EdgeInsets.fromLTRB(32, 26, 32, 34) : const EdgeInsets.fromLTRB(40, 34, 40, 32),
              child: Center(child: child),
            ),
          ),
        ),
      ),
      Container(
        constraints: const BoxConstraints(maxWidth: 260),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
          color: BrandColors.oliveDark,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: BrandColors.gold, width: 1.6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(categoryIcon, color: BrandColors.goldBright, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                categoryLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontFamily: brandFontFamily, fontWeight: FontWeight.w700, fontSize: 14.5, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _FramePainter extends CustomPainter {
  _FramePainter({required this.green, required this.dark, required this.gold, required this.panel});
  final Color green;
  final Color dark;
  final Color gold;
  final Color panel;

  /// مستطيل بطرفين مدبّبين في منتصف الجانبين، ونتوء في منتصف الأسفل.
  Path _outer(Rect r, double tip) => Path()
    ..moveTo(r.left + 12, r.top)
    ..lineTo(r.right - 12, r.top)
    ..quadraticBezierTo(r.right, r.top, r.right, r.top + 12)
    ..lineTo(r.right, r.center.dy - 22)
    ..lineTo(r.right + tip, r.center.dy)
    ..lineTo(r.right, r.center.dy + 22)
    ..lineTo(r.right, r.bottom - 12)
    ..quadraticBezierTo(r.right, r.bottom, r.right - 12, r.bottom)
    ..lineTo(r.center.dx + 18, r.bottom)
    ..lineTo(r.center.dx, r.bottom + tip)
    ..lineTo(r.center.dx - 18, r.bottom)
    ..lineTo(r.left + 12, r.bottom)
    ..quadraticBezierTo(r.left, r.bottom, r.left, r.bottom - 12)
    ..lineTo(r.left, r.center.dy + 22)
    ..lineTo(r.left - tip, r.center.dy)
    ..lineTo(r.left, r.center.dy - 22)
    ..lineTo(r.left, r.top + 12)
    ..quadraticBezierTo(r.left, r.top, r.left + 12, r.top)
    ..close();

  /// اللوحة الداخلية: زوايا مقعّرة وحواف مقوّسة نحو الداخل في منتصف الجانبين.
  Path _panel(Rect r) {
    const k = 16.0;
    return Path()
      ..moveTo(r.left + k, r.top)
      ..lineTo(r.center.dx - 30, r.top)
      ..quadraticBezierTo(r.center.dx, r.top + 10, r.center.dx + 30, r.top)
      ..lineTo(r.right - k, r.top)
      ..arcToPoint(Offset(r.right, r.top + k), radius: const Radius.circular(k), clockwise: false)
      ..lineTo(r.right, r.center.dy - 26)
      ..quadraticBezierTo(r.right - 14, r.center.dy, r.right, r.center.dy + 26)
      ..lineTo(r.right, r.bottom - k)
      ..arcToPoint(Offset(r.right - k, r.bottom), radius: const Radius.circular(k), clockwise: false)
      ..lineTo(r.center.dx + 30, r.bottom)
      ..quadraticBezierTo(r.center.dx, r.bottom - 10, r.center.dx - 30, r.bottom)
      ..lineTo(r.left + k, r.bottom)
      ..arcToPoint(Offset(r.left, r.bottom - k), radius: const Radius.circular(k), clockwise: false)
      ..lineTo(r.left, r.center.dy + 26)
      ..quadraticBezierTo(r.left + 14, r.center.dy, r.left, r.center.dy - 26)
      ..lineTo(r.left, r.top + k)
      ..arcToPoint(Offset(r.left + k, r.top), radius: const Radius.circular(k), clockwise: false)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Rect.fromLTRB(8, 0, size.width - 8, size.height - 8);
    final path = _outer(outer, 8);
    canvas.drawShadow(path, Colors.black, 5, false);
    canvas.drawPath(path, Paint()..shader = LinearGradient(colors: [green, dark]).createShader(outer));
    final stroke = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, stroke..strokeWidth = 2.4);
    canvas.drawPath(_outer(outer.deflate(5), 6), stroke..strokeWidth = 0.9);
    // زخرفة الزوايا: نجمة وورقتان نحاسيتان.
    final leaf = Paint()..color = copperLight.withValues(alpha: 0.85);
    final gp = Paint()..color = gold.withValues(alpha: 0.9);
    for (final (dx, dy) in [(1.0, 1.0), (-1.0, 1.0), (1.0, -1.0), (-1.0, -1.0)]) {
      final c = Offset(dx > 0 ? outer.left + 17 : outer.right - 17, dy > 0 ? outer.top + 17 : outer.bottom - 17);
      drawStar(canvas, c, 7, gp);
      canvas.drawOval(Rect.fromCenter(center: c + Offset(dx * 13, 0), width: 10, height: 4.5), leaf);
      canvas.drawOval(Rect.fromCenter(center: c + Offset(0, dy * 13), width: 4.5, height: 10), leaf);
    }
    final inner = Rect.fromLTRB(outer.left + 26, outer.top + 22, outer.right - 26, outer.bottom - 22);
    canvas.drawPath(_panel(inner), Paint()..color = panel);
    canvas.drawPath(
      _panel(inner),
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawPath(
      _panel(inner.deflate(5)),
      Paint()
        ..color = gold.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.green != green || old.panel != panel || old.gold != gold;
}

/// حالة الخيار المزخرف.
enum OrnateState { idle, selected, correct, wrong, dimmed }

/// خيار مشطوف الطرفين: أخضر بحد نحاسي، والمختار نحاسي، والصحيح أخضر ساطع، والخاطئ أحمر.
class OrnateOption extends StatefulWidget {
  const OrnateOption({super.key, required this.label, required this.state, required this.onTap, this.letter, this.icon, this.tall = false});
  final String label;
  final String? letter;
  final IconData? icon;
  final OrnateState state;
  final VoidCallback? onTap;
  final bool tall;

  @override
  State<OrnateOption> createState() => _OrnateOptionState();
}

class _OrnateOptionState extends State<OrnateOption> {
  bool _pressed = false;
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final (Color top, Color bottom, Color edge) = switch (s) {
      OrnateState.correct => (const Color(0xFF3C9A5F), const Color(0xFF2E7D4F), const Color(0xFFE6C45A)),
      OrnateState.wrong => (const Color(0xFFD0503F), const Color(0xFFB03A2E), copperLight),
      OrnateState.selected => (copperLight, copper, const Color(0xFFE6C45A)),
      OrnateState.dimmed => (
        BrandColors.olive.withValues(alpha: 0.45),
        BrandColors.oliveDark.withValues(alpha: 0.45),
        copper.withValues(alpha: 0.4),
      ),
      OrnateState.idle => (
        _hover ? Color.lerp(BrandColors.olive, Colors.white, 0.12)! : BrandColors.olive,
        BrandColors.oliveDark,
        _hover ? const Color(0xFFE6C45A) : copper,
      ),
    };
    final mark = switch (s) {
      OrnateState.correct => Icons.check_circle,
      OrnateState.wrong => Icons.cancel,
      _ => null,
    };
    final semantic = switch (s) {
      OrnateState.correct => '${widget.label}، الإجابة الصحيحة',
      OrnateState.wrong => '${widget.label}، اختيارك غير صحيح',
      OrnateState.selected => '${widget.label}، اخترته',
      _ => widget.label,
    };
    final active = widget.onTap != null;
    final text = TextStyle(
      fontFamily: brandFontFamily,
      color: Colors.white,
      fontSize: widget.tall ? 19 : (compactRound(context) ? 16 : 17),
      fontWeight: FontWeight.w700,
      height: compactRound(context) ? 1.3 : 1.45,
    );
    return Semantics(
      button: true,
      enabled: active,
      label: semantic,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: active ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTapDown: active ? (_) => setState(() => _pressed = true) : null,
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) => setState(() => _pressed = false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _pressed ? 0.97 : 1,
            duration: const Duration(milliseconds: 90),
            child: CustomPaint(
              painter: _OptionPainter(top: top, bottom: bottom, edge: edge),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: widget.tall ? 92 : (compactRound(context) ? 50 : 58)),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 30, vertical: compactRound(context) ? 7 : 11),
                  child: widget.tall
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(mark ?? widget.icon, color: Colors.white, size: 28),
                            const SizedBox(height: 4),
                            Text(widget.label, style: text),
                          ],
                        )
                      : Row(
                          children: [
                            if (widget.letter != null) Text('${widget.letter} - ', style: text),
                            Expanded(child: Text(widget.label, style: text)),
                            if (mark != null) ...[const SizedBox(width: 8), Icon(mark, color: Colors.white)],
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionPainter extends CustomPainter {
  _OptionPainter({required this.top, required this.bottom, required this.edge});
  final Color top;
  final Color bottom;
  final Color edge;

  Path _shape(Rect r) {
    final tip = math.min(16.0, r.height * 0.32);
    return Path()
      ..moveTo(r.left + tip, r.top)
      ..lineTo(r.right - tip, r.top)
      ..lineTo(r.right, r.center.dy)
      ..lineTo(r.right - tip, r.bottom)
      ..lineTo(r.left + tip, r.bottom)
      ..lineTo(r.left, r.center.dy)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(1.5);
    final p = _shape(r);
    canvas.drawShadow(p, Colors.black, 2.5, false);
    canvas.drawPath(
      p,
      Paint()..shader = LinearGradient(colors: [top, bottom], begin: Alignment.topCenter, end: Alignment.bottomCenter).createShader(r),
    );
    canvas.drawPath(
      p,
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
    canvas.drawPath(
      _shape(r.deflate(5)),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_OptionPainter old) => old.top != top || old.edge != edge;
}

/// العدّاد في وسط شريط سفلي أخضر، وعلى جانبيه خانتان بمعلومات اللاعب في الجولة.
class TimerPanel extends StatelessWidget {
  const TimerPanel({super.key, required this.remaining, required this.total, required this.start, required this.end, this.waiting = false});
  final double remaining;
  final double total;

  /// خانتا الجانبين: (أيقونة، قيمة، وصف).
  final (IconData, String, String) start;
  final (IconData, String, String) end;

  /// قبل بدء العدّاد (مشاهدة لقطة السؤال).
  final bool waiting;

  @override
  Widget build(BuildContext context) {
    final seconds = remaining.ceil();
    final color = seconds <= 3 ? const Color(0xFFFF6B5A) : (seconds <= 7 ? const Color(0xFFFFB74D) : BrandColors.goldBright);
    Widget slot((IconData, String, String) s) => Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(s.$1, color: BrandColors.goldBright, size: 20),
              const SizedBox(width: 4),
              Text(
                s.$2,
                style: TextStyle(fontFamily: brandFontFamily, fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
              ),
            ],
          ),
          Text(
            s.$3,
            style: TextStyle(fontFamily: brandFontFamily, fontSize: 12, color: Colors.white70),
          ),
        ],
      ),
    );
    final clock = SizedBox.square(
      dimension: 86,
      child: CustomPaint(
        painter: _ClockPainter(
          value: total == 0 ? 0 : (remaining / total).clamp(0, 1),
          color: color,
          gold: BrandColors.gold,
          fill: BrandColors.oliveDark,
        ),
        child: Center(
          child: waiting
              ? Icon(Icons.play_circle_outline, color: BrandColors.goldBright, size: 34)
              : Text(
                  '00:${seconds.toString().padLeft(2, '0')}',
                  style: TextStyle(fontFamily: brandFontFamily, fontSize: 21, fontWeight: FontWeight.w800, color: color),
                ),
        ),
      ),
    );
    return Semantics(
      label: waiting ? 'شاهد اللقطة، ثم يبدأ العدّاد' : 'بقي $seconds ثانية',
      excludeSemantics: true,
      child: SizedBox(
        height: compactRound(context) ? 78 : 92,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              top: 14,
              bottom: 14,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [BrandColors.olive, BrandColors.oliveDark],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(color: BrandColors.gold, width: 1.6),
                ),
              ),
            ),
            Row(
              children: [
                slot(start),
                seconds <= 3 && seconds > 0 && !waiting
                    ? TweenAnimationBuilder<double>(
                        key: ValueKey(seconds),
                        tween: Tween(begin: 1.1, end: 1),
                        duration: const Duration(milliseconds: 400),
                        builder: (_, k, c) => Transform.scale(scale: k, child: c),
                        child: clock,
                      )
                    : clock,
                slot(end),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ClockPainter extends CustomPainter {
  _ClockPainter({required this.value, required this.color, required this.gold, required this.fill});
  final double value;
  final Color color;
  final Color gold;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(c, r, Paint()..color = gold);
    canvas.drawCircle(c, r - 3, Paint()..color = fill);
    final rect = Rect.fromCircle(center: c, radius: r - 8);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = Colors.white12
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 5,
    );
    canvas.drawCircle(
      c,
      r - 14,
      Paint()
        ..color = gold.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_ClockPainter old) => old.value != value || old.color != color;
}

/// ثلاث نجوم تمتلئ بحسب دقة اللاعب في الجولة حتى الآن (برونزية 50%، فضية 70%، ذهبية 90%).
class MedalStars extends StatelessWidget {
  const MedalStars({super.key, required this.correct, required this.answered});
  final int correct;
  final int answered;

  @override
  Widget build(BuildContext context) {
    final r = answered == 0 ? 0.0 : correct / answered;
    final filled = answered == 0 ? 0 : (r >= 0.9 ? 3 : (r >= 0.7 ? 2 : (r >= 0.5 ? 1 : 0)));
    return Semantics(
      label: 'نجوم الجولة: $filled من 3',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: BrandColors.oliveDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: BrandColors.gold, width: 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Icon(i < filled ? Icons.star_rounded : Icons.star_outline_rounded, size: 22, color: const Color(0xFFE6B422)),
              ),
          ],
        ),
      ),
    );
  }
}
