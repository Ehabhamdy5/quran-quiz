import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../data/game_api.dart';
import '../data/local_store.dart';
import '../data/models.dart';
import 'brand.dart';
import 'round_screen.dart';

/// رابط اللعبة الذي يُرفق بالمشاركة.
const shareUrl = 'https://ehabhamdy5.github.io/quran-quiz/';

/// نتيجة الجولة: نقاط متحركة، تقييم، أفضل نتيجة، مراجعة الأخطاء، ومشاركة وإعادة.
class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key, required this.summary, this.review = const [], this.api, this.categoryId});
  final RoundSummary summary;
  final List<ReviewItem> review;

  /// لإعادة جولة من التصنيف نفسه؛ إن غاب لا يظهر زر الإعادة.
  final GameApi? api;
  final int? categoryId;

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  int? _previousBest;
  bool _recorded = false;

  @override
  void initState() {
    super.initState();
    _record();
  }

  Future<void> _record() async {
    try {
      final store = await LocalStore.open();
      final prev = await store.recordScore(widget.categoryId, widget.summary.score);
      if (mounted) {
        setState(() {
          _previousBest = prev;
          _recorded = true;
        });
      }
    } catch (_) {
      // التخزين المحلي غير متاح (وضع التصفح الخاص مثلًا): نكمل بلا أفضل نتيجة.
      if (mounted) setState(() => _recorded = true);
    }
  }

  String get _shareText {
    final s = widget.summary;
    final category = widget.categoryId == null ? '' : ' في «${categoryNames[widget.categoryId]}»';
    return 'حصلت على ${s.score} نقطة (${s.correct} من ${s.total})$category في «اختبر معلوماتك القرآنية» من مركز تفسير.\n'
        'جرّبها: $shareUrl';
  }

  Future<void> _share() async {
    try {
      await SharePlus.instance.share(ShareParams(text: _shareText));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: _shareText));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نُسخت النتيجة، الصقها حيث تريد')));
      }
    }
  }

  void _replay() {
    final api = widget.api!;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => RoundScreen(api: api, categoryId: widget.categoryId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = widget.summary;
    final ratio = s.total == 0 ? 0.0 : s.correct / s.total;
    final mistakes = widget.review.where((r) => !r.isCorrect).toList();
    final isRecord = _recorded && (_previousBest == null || s.score > _previousBest!) && s.score > 0;

    return Scaffold(
      appBar: AppBar(title: const Text('نتيجة الجولة'), automaticallyImplyLeading: false),
      body: SafeArea(
        child: Readable(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                  child: Column(
                    children: [
                      _ScoreRing(ratio: ratio, score: s.score),
                      const SizedBox(height: 12),
                      Text(_rating(ratio), style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
                      const SizedBox(height: 4),
                      Text('${s.correct} إجابات صحيحة من ${s.total}', style: theme.textTheme.titleMedium),
                      if (widget.categoryId != null) Text('تصنيف: ${categoryNames[widget.categoryId]}', style: theme.textTheme.bodySmall),
                      const SizedBox(height: 12),
                      if (isRecord && _previousBest != null)
                        _Pill(icon: Icons.emoji_events, text: 'رقم قياسي جديد! أفضل نتيجة سابقة: $_previousBest')
                      else if (_previousBest != null)
                        _Pill(icon: Icons.history, text: 'أفضل نتيجة لك: $_previousBest', muted: true),
                      if (s.correct == s.total && s.total > 0) ...[
                        const SizedBox(height: 8),
                        const _Pill(icon: Icons.workspace_premium, text: 'جولة كاملة بلا خطأ'),
                      ],
                    ],
                  ),
                ),
              ),
              if (s.promotedTo != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: BrandColors.oliveDark, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    children: [
                      const Icon(Icons.military_tech, color: BrandColors.goldBright, size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'بارك الله فيك، انتقلت إلى المستوى «${levelNames[s.promotedTo] ?? s.promotedTo}»',
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  if (widget.api != null) ...[
                    Expanded(
                      child: FilledButton.icon(onPressed: _replay, icon: const Icon(Icons.replay), label: const Text('جولة أخرى')),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: OutlinedButton.icon(onPressed: _share, icon: const Icon(Icons.share), label: const Text('شارك نتيجتك')),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('العودة')),
              if (mistakes.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('راجع ما فاتك (${mistakes.length})', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text('كل خطأ فائدة جديدة: هذه إجابات الأسئلة التي لم تُصبها.', style: theme.textTheme.bodySmall),
                const SizedBox(height: 8),
                for (final m in mistakes) ...[_MistakeTile(item: m), const SizedBox(height: 8)],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _rating(double ratio) {
  if (ratio >= 1) return 'ممتاز! أحسنت كل الإحسان';
  if (ratio >= 0.8) return 'رائع، بارك الله فيك';
  if (ratio >= 0.6) return 'جيد جدًّا، واصل';
  if (ratio >= 0.4) return 'بداية طيبة، والمراجعة تزيدك';
  return 'كل جولة تزيدك علمًا، حاول مرة أخرى';
}

/// حلقة نسبة الإجابات الصحيحة، والنقاط في وسطها تعدّ من الصفر.
class _ScoreRing extends StatelessWidget {
  const _ScoreRing({required this.ratio, required this.score});
  final double ratio;
  final int score;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'نتيجتك $score نقطة',
    excludeSemantics: true,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => SizedBox.square(
        dimension: 168,
        child: CustomPaint(
          painter: _RingPainter(ratio * t),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${(score * t).round()}', style: Theme.of(context).textTheme.displaySmall),
                Text('نقطة', style: Theme.of(context).textTheme.labelMedium),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = size.width * 0.075;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(
      r,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = BrandColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    canvas.drawArc(
      r,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..color = progress >= 0.6 ? BrandColors.olive : BrandColors.gold
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text, this.muted = false});
  final IconData icon;
  final String text;
  final bool muted;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(color: muted ? BrandColors.cream : const Color(0xFFF6EBD2), borderRadius: BorderRadius.circular(24)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: muted ? BrandColors.muted : BrandColors.gold),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: muted ? BrandColors.muted : BrandColors.deepGreen),
          ),
        ),
      ],
    ),
  );
}

class _MistakeTile extends StatelessWidget {
  const _MistakeTile({required this.item});
  final ReviewItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        leading: Icon(item.timedOut ? Icons.timer_off : Icons.cancel, color: BrandColors.wrong),
        title: Text(item.prompt, style: theme.textTheme.bodyLarge, maxLines: 2, overflow: TextOverflow.ellipsis),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('الإجابة الصحيحة', style: theme.textTheme.titleSmall),
          Text(item.correctText, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 8),
          Text('فائدة', style: theme.textTheme.titleSmall),
          Text(item.benefit, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 4),
          Text('المصدر: ${item.sourceText}', style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
