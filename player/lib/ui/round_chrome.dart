import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'ornaments.dart';

/// هوية شاشة السؤال: سطح فاتح كبقية التطبيق، وقوس رفيع وزخرفة خفيفة في الأعلى فقط،
/// حتى تبقى الهوية القرآنية حاضرة دون أن تنافس السؤال وخياراته.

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

/// شاشات الجوال القصيرة: تصغير طفيف للمسافات ليظهر السؤال وخياراته كاملة.
bool compactRound(BuildContext context) => MediaQuery.sizeOf(context).height < 760;

/// خلفية الجولة: السطح الكريمي نفسه، وفي أعلاه قوس رفيع بزخرفة خفيفة خلف الشريط العلوي (مساحة غير تفاعلية).
class RoundBackdrop extends StatelessWidget {
  const RoundBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: BrandColors.cream,
    child: CustomPaint(
      painter: _ArchPainter(line: BrandColors.gold, fill: BrandColors.paper, pattern: BrandColors.olive),
      child: child,
    ),
  );
}

class _ArchPainter extends CustomPainter {
  _ArchPainter({required this.line, required this.fill, required this.pattern});
  final Color line;
  final Color fill;
  final Color pattern;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    const band = 64.0;
    // قوس واحد مدبّب في الوسط، يحدّ منطقة الشريط العلوي.
    final arch = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, band)
      ..lineTo(w * 0.62, band)
      ..quadraticBezierTo(w * 0.5, band + 14, w * 0.38, band)
      ..lineTo(0, band)
      ..close();
    canvas.drawPath(arch, Paint()..color = fill);
    canvas.save();
    canvas.clipPath(arch);
    final lines = Paint()
      ..color = pattern.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var y = 0.0; y < band + 30; y += 32) {
      for (var x = 0.0; x < w + 32; x += 32) {
        for (final a in const [0.0, math.pi / 4]) {
          canvas.save();
          canvas.translate(x, y);
          canvas.rotate(a);
          canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: 14, height: 14), lines);
          canvas.restore();
        }
      }
    }
    canvas.restore();
    final edge = Path()
      ..moveTo(0, band)
      ..lineTo(w * 0.38, band)
      ..quadraticBezierTo(w * 0.5, band + 14, w * 0.62, band)
      ..lineTo(w, band);
    canvas.drawPath(
      edge,
      Paint()
        ..color = line.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    drawStar(canvas, Offset(w * 0.5, band + 7), 4, Paint()..color = line.withValues(alpha: 0.8));
  }

  @override
  bool shouldRepaint(_ArchPainter old) => old.line != line || old.fill != fill || old.pattern != pattern;
}

/// الشريط العلوي: ثلاثة عناصر فقط، الخروج والتقدّم والنقاط.
class RoundHeader extends StatelessWidget {
  const RoundHeader({super.key, required this.current, required this.total, required this.score, required this.onClose, this.floating});
  final int current;
  final int total;
  final int score;
  final VoidCallback onClose;

  /// النقاط الطافية بعد الإجابة الصحيحة.
  final Widget? floating;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          IconButton(
            tooltip: 'خروج من الجولة',
            onPressed: onClose,
            icon: Icon(Icons.close, color: BrandColors.deepGreen, size: 26),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: RoundProgress(current: current, total: total),
          ),
          const SizedBox(width: 12),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Semantics(
                label: 'نقاطك $score',
                excludeSemantics: true,
                child: Container(
                  constraints: const BoxConstraints(minHeight: minTouch - 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: BrandColors.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: BrandColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star_rounded, color: BrandColors.gold, size: 20),
                      const SizedBox(width: 4),
                      Text('$score', style: theme.textTheme.titleMedium?.copyWith(height: 1.2)),
                      const SizedBox(width: 4),
                      Text('نقطة', style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
              if (floating != null) PositionedDirectional(top: 36, end: 4, child: floating!),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

/// التقدّم في الجولة: «3/10» بخط واضح، وشريط رفيع تحته.
class RoundProgress extends StatelessWidget {
  const RoundProgress({super.key, required this.current, required this.total});
  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: 'السؤال $current من $total',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('السؤال', style: theme.textTheme.bodySmall?.copyWith(color: BrandColors.deepGreen)),
              const SizedBox(width: 6),
              Text('$current/$total', textDirection: TextDirection.ltr, style: theme.textTheme.titleMedium?.copyWith(height: 1.2)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : (current / total).clamp(0, 1),
              minHeight: 5,
              color: BrandColors.olive,
              backgroundColor: BrandColors.border,
            ),
          ),
        ],
      ),
    );
  }
}

/// عدّاد الوقت: شريط رفيع أعلى الشاشة، يتحول إلى الأحمر مع تنبيه واضح في آخر خمس ثوانٍ.
class TimerBar extends StatelessWidget {
  const TimerBar({super.key, required this.remaining, required this.total, this.waiting = false});
  final double remaining;
  final double total;

  /// قبل بدء العدّاد (مشاهدة لقطة السؤال).
  final bool waiting;

  /// الثواني الأخيرة التي يظهر فيها التنبيه.
  static const urgentFrom = 5;

  @override
  Widget build(BuildContext context) {
    final seconds = remaining.ceil();
    final urgent = !waiting && seconds <= urgentFrom;
    final color = urgent ? BrandColors.wrong : (seconds <= 10 ? BrandColors.warning : BrandColors.olive);
    final value = waiting || total == 0 ? 1.0 : (remaining / total).clamp(0.0, 1.0);
    final label = waiting
        ? 'شاهد اللقطة، ثم يبدأ العدّاد'
        : (urgent
              ? 'أسرع! بقي $seconds ${seconds == 1 ? 'ثانية' : (seconds == 2 ? 'ثانيتان' : 'ثوانٍ')}'
              : '00:${seconds.toString().padLeft(2, '0')}');
    final row = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: urgent ? BrandColors.wrongTint : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: urgent ? BrandColors.wrong : Colors.transparent, width: 1.2),
      ),
      child: Row(
        children: [
          Icon(waiting ? Icons.play_circle_outline : (urgent ? Icons.alarm : Icons.timer_outlined), size: 20, color: color),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: value, minHeight: urgent ? 8 : 6, color: color, backgroundColor: BrandColors.border),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            flex: 2,
            child: Text(
              label,
              textDirection: urgent || waiting ? null : TextDirection.ltr,
              style: TextStyle(
                fontFamily: brandFontFamily,
                fontSize: urgent ? 15 : 14.5,
                fontWeight: FontWeight.w800,
                color: urgent ? BrandColors.wrong : BrandColors.deepGreen,
              ),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      label: waiting ? 'شاهد اللقطة، ثم يبدأ العدّاد' : 'بقي $seconds ثانية',
      liveRegion: urgent,
      excludeSemantics: true,
      child: urgent && seconds > 0
          ? TweenAnimationBuilder<double>(
              key: ValueKey(seconds),
              tween: Tween(begin: 1.04, end: 1),
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOut,
              builder: (_, k, c) => Transform.scale(scale: k, child: c),
              child: row,
            )
          : row,
    );
  }
}

/// بطاقة السؤال: سطح أبيض بإطار رفيع، والزخرفة طبقة خلفية لا تقصّ النص، وشارة التصنيف في أعلاها.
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
        padding: const EdgeInsets.only(top: 15),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: BrandColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: BrandColors.gold.withValues(alpha: 0.55)),
            boxShadow: const [BoxShadow(color: Color(0x0F3F4B26), blurRadius: 10, offset: Offset(0, 3))],
          ),
          child: CustomPaint(
            painter: _CardOrnament(BrandColors.gold),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: compactRound(context) ? 96 : 120),
              child: Padding(
                // حشو أفقي واسع (22) حتى لا يقترب النص من الحافتين.
                padding: const EdgeInsets.fromLTRB(22, 30, 22, 18),
                child: Center(child: child),
              ),
            ),
          ),
        ),
      ),
      Container(
        constraints: const BoxConstraints(maxWidth: 260),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: BrandColors.paper,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: BrandColors.gold.withValues(alpha: 0.55)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(categoryIcon, color: BrandColors.olive, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                categoryLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontFamily: brandFontFamily, fontWeight: FontWeight.w700, fontSize: 14.5, color: BrandColors.deepGreen),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// زخرفة رفيعة جدًّا في زوايا بطاقة السؤال، خلف النص.
class _CardOrnament extends CustomPainter {
  _CardOrnament(this.gold);
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = gold.withValues(alpha: 0.35);
    for (final c in [
      const Offset(14, 14),
      Offset(size.width - 14, 14),
      Offset(14, size.height - 14),
      Offset(size.width - 14, size.height - 14),
    ]) {
      drawStar(canvas, c, 4.5, p);
    }
  }

  @override
  bool shouldRepaint(_CardOrnament old) => old.gold != gold;
}

/// حالة خيار الإجابة.
enum OptionState { idle, selected, correct, wrong, other }

/// خيار إجابة على السطح الفاتح: حرف الاختيار في دائرة ثابتة الموضع، وارتفاع موحّد،
/// وبعد الكشف أيقونة ونص («الإجابة الصحيحة» أو «اختيارك») مع اللون، والخيارات الأخرى تبقى ظاهرة للمقارنة.
class AnswerOption extends StatefulWidget {
  const AnswerOption({
    super.key,
    required this.label,
    required this.state,
    required this.onTap,
    this.letter,
    this.icon,
    this.tall = false,
    this.fontSize = 17,
  });
  final String label;
  final String? letter;
  final IconData? icon;
  final OptionState state;
  final VoidCallback? onTap;

  /// زرّا صواب/خطأ: أطول، والنص والأيقونة في الوسط.
  final bool tall;

  /// حجم الخط، موحّد لكل خيارات السؤال ويصغر قليلًا مع الإجابات الطويلة.
  final double fontSize;

  @override
  State<AnswerOption> createState() => _AnswerOptionState();
}

class _AnswerOptionState extends State<AnswerOption> {
  bool _pressed = false;
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final active = widget.onTap != null;
    final (Color fill, Color border, Color fg, double width) = switch (s) {
      OptionState.correct => (BrandColors.correct, BrandColors.correct, Colors.white, 2),
      OptionState.wrong => (BrandColors.wrong, BrandColors.wrong, Colors.white, 2),
      OptionState.selected => (BrandColors.correctTint, BrandColors.olive, BrandColors.deepGreen, 2),
      OptionState.other => (BrandColors.paper, BrandColors.border, BrandColors.muted, 1.2),
      OptionState.idle => (
        _hover ? BrandColors.correctTint : BrandColors.card,
        _hover ? BrandColors.olive : BrandColors.border,
        BrandColors.deepGreen,
        _hover ? 1.8 : 1.4,
      ),
    };
    final (IconData? mark, String? status) = switch (s) {
      OptionState.correct => (Icons.check_circle, 'الإجابة الصحيحة'),
      OptionState.wrong => (Icons.cancel, 'اختيارك'),
      _ => (null, null),
    };
    final semantic = switch (s) {
      OptionState.correct => '${widget.label}، الإجابة الصحيحة',
      OptionState.wrong => '${widget.label}، اختيارك غير صحيح',
      OptionState.selected => '${widget.label}، اخترته',
      _ => widget.label,
    };
    final text = TextStyle(fontFamily: brandFontFamily, color: fg, fontSize: widget.fontSize, fontWeight: FontWeight.w700, height: 1.45);
    final statusLine = status == null
        ? null
        : Text.rich(
            TextSpan(
              children: [
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(mark, color: Colors.white, size: 16),
                ),
                TextSpan(text: ' $status'),
              ],
            ),
            style: TextStyle(fontFamily: brandFontFamily, color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700),
          );
    final letterCircle = widget.letter == null
        ? null
        : Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fg == Colors.white ? Colors.white.withValues(alpha: 0.22) : BrandColors.paper,
              border: Border.all(color: fg == Colors.white ? Colors.white54 : BrandColors.border),
            ),
            child: Text(
              widget.letter!,
              style: TextStyle(fontFamily: brandFontFamily, color: fg, fontWeight: FontWeight.w800, fontSize: 15, height: 1.2),
            ),
          );
    final body = widget.tall
        ? Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(mark ?? widget.icon, color: fg == Colors.white ? Colors.white : BrandColors.olive, size: 28),
              const SizedBox(height: 4),
              Text(widget.label, style: text.copyWith(fontSize: 19)),
              ?statusLine,
            ],
          )
        : Row(
            children: [
              ?letterCircle,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(widget.label, style: text),
                    ?statusLine,
                  ],
                ),
              ),
            ],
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
          child: _CorrectPop(
            active: s == OptionState.correct,
            child: AnimatedScale(
              scale: _pressed ? 0.98 : 1,
              duration: const Duration(milliseconds: 90),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                constraints: BoxConstraints(minHeight: widget.tall ? 92 : (compactRound(context) ? 56 : 62)),
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: widget.tall ? 10 : 9),
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: border, width: width),
                  boxShadow: s == OptionState.idle
                      ? const [BoxShadow(color: Color(0x0F3F4B26), blurRadius: 6, offset: Offset(0, 2))]
                      : null,
                ),
                child: body,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// نبضة قصيرة للخيار الصحيح لحظة الكشف: تكبير خفيف ثم عودة.
class _CorrectPop extends StatelessWidget {
  const _CorrectPop({required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) => !active
      ? child
      : TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 420),
          builder: (_, t, c) => Transform.scale(scale: 1 + 0.05 * math.sin(t * math.pi), child: c),
          child: child,
        );
}

/// نجوم الدقة: ثلاث نجوم تمتلئ بحسب نسبة الإجابات الصحيحة في الجولة حتى الآن، مع اسمها وشرحها عند الضغط.
class MedalStars extends StatelessWidget {
  const MedalStars({super.key, required this.correct, required this.answered});
  final int correct;
  final int answered;

  static const explanation = 'نجوم الدقة: نجمة عند 50% إجابات صحيحة، ونجمتان عند 70%، وثلاث عند 90%. وهي ميدالية الجولة في النهاية.';

  @override
  Widget build(BuildContext context) {
    final r = answered == 0 ? 0.0 : correct / answered;
    final filled = answered == 0 ? 0 : (r >= 0.9 ? 3 : (r >= 0.7 ? 2 : (r >= 0.5 ? 1 : 0)));
    return Tooltip(
      message: explanation,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 5),
      child: Semantics(
        label: 'دقتك: $filled من 3 نجوم، $correct صحيحة من $answered',
        excludeSemantics: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: minTouch),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('دقتك', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: BrandColors.deepGreen)),
              const SizedBox(width: 4),
              for (var i = 0; i < 3; i++)
                Icon(i < filled ? Icons.star_rounded : Icons.star_outline_rounded, size: 22, color: BrandColors.gold),
              const SizedBox(width: 2),
              Icon(Icons.info_outline, size: 16, color: BrandColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// نجوم صغيرة تنطلق من المركز ثم تتلاشى: مكافأة بصرية للإجابة الصحيحة.
class RewardBurst extends StatelessWidget {
  const RewardBurst({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, t, _) =>
          t >= 1 ? const SizedBox.shrink() : CustomPaint(size: Size.infinite, painter: _BurstPainter(t, BrandColors.goldBright)),
    ),
  );
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.5, size.height * 0.5);
    final reach = math.max(size.width, size.height) * 0.55;
    final paint = Paint()..color = color.withValues(alpha: (1 - t).clamp(0, 1));
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6 + 0.2;
      final d = reach * t * (i.isEven ? 1 : 0.75);
      drawFivePointStar(canvas, c + Offset(math.cos(a) * d, math.sin(a) * d * 0.5), 5 + 3 * (1 - t), paint);
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t;
}
