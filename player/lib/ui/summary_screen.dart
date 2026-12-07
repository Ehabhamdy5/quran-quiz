import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../data/game_api.dart';
import '../data/local_store.dart';
import '../data/models.dart';
import 'brand.dart';
import 'extras.dart';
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
  final _cardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    Sfx.finish();
    _record();
  }

  Future<void> _record() async {
    try {
      final store = await LocalStore.open();
      // نقاط تحدي اليوم مضاعفة، فلا تدخل في «أفضل نتيجة» للجولات العادية.
      final prev = widget.summary.kind == 'normal'
          ? await store.recordScore(widget.categoryId, widget.summary.score)
          : store.best(widget.categoryId);
      if (widget.summary.kind != 'normal') LocalStore.changes.value++;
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
    final where = switch (s.kind) {
      'daily' => ' في تحدي اليوم',
      _ => widget.categoryId == null ? '' : ' في «${categoryNames[widget.categoryId]}»',
    };
    return 'حصلت على ${s.score} نقطة (${s.correct} من ${s.total})$where في «اختبر معلوماتك القرآنية» من مركز تفسير.\n'
        'جرّبها: $shareUrl';
  }

  /// رابط يفتح الأسئلة نفسها لصديق، ثم يقارن النتيجتين.
  String? get _challengeLink {
    final s = widget.summary;
    if (s.roundId == null || s.kind == 'challenge') return null;
    return '$shareUrl?challenge=${s.roundId}';
  }

  Future<void> _shareMessage(String text) async {
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نُسخ النص، الصقه حيث تريد')));
      }
    }
  }

  Future<void> _shareImage() async {
    try {
      final png = await captureBoundary(_cardKey);
      if (png == null) return await _shareMessage(_shareText);
      await SharePlus.instance.share(
        ShareParams(
          text: _shareText,
          files: [XFile.fromData(Uint8List.fromList(png), mimeType: 'image/png', name: 'quran-quiz-result.png')],
          fileNameOverrides: ['quran-quiz-result.png'],
        ),
      );
    } catch (_) {
      await _shareMessage(_shareText);
    }
  }

  Future<void> _challengeFriend() {
    final s = widget.summary;
    return _shareMessage(
      'حصلت على ${s.score} نقطة في «اختبر معلوماتك القرآنية» من مركز تفسير. '
      'هل تتفوق عليّ بالأسئلة نفسها؟\n${_challengeLink!}',
    );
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
    final isRecord = s.kind == 'normal' && _recorded && (_previousBest == null || s.score > _previousBest!) && s.score > 0;
    final title = switch (s.kind) {
      'daily' => 'نتيجة تحدي اليوم',
      'challenge' => 'نتيجة التحدي',
      _ => 'نتيجة الجولة',
    };

    return Scaffold(
      appBar: AppBar(title: Text(title), automaticallyImplyLeading: false),
      body: SafeArea(
        child: Readable(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              RepaintBoundary(
                key: _cardKey,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                    child: Column(
                      children: [
                        _ScoreRing(ratio: ratio, score: s.score),
                        const SizedBox(height: 12),
                        Text(_rating(ratio), style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
                        const SizedBox(height: 4),
                        Text('${s.correct} إجابات صحيحة من ${s.total}', style: theme.textTheme.titleMedium),
                        if (s.kind == 'daily')
                          Text('نقاط تحدي اليوم مضاعفة', style: theme.textTheme.bodySmall)
                        else if (widget.categoryId != null)
                          Text('تصنيف: ${categoryNames[widget.categoryId]}', style: theme.textTheme.bodySmall),
                        const SizedBox(height: 12),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (isRecord && _previousBest != null)
                              _Pill(icon: Icons.emoji_events, text: 'رقم قياسي جديد! السابق: $_previousBest')
                            else if (s.kind == 'normal' && _previousBest != null)
                              _Pill(icon: Icons.history, text: 'أفضل نتيجة لك: $_previousBest', muted: true),
                            if (s.dayStreak >= 2) _Pill(icon: Icons.local_fire_department, text: '${s.dayStreak} أيام متتالية'),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const BrandMark(size: 22),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'اختبر معلوماتك القرآنية · مركز تفسير',
                                style: theme.textTheme.labelMedium,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (s.opponent != null) ...[const SizedBox(height: 12), _ChallengeResult(me: s, opponent: s.opponent!)],
              if (s.newBadges.isNotEmpty) ...[const SizedBox(height: 12), _NewBadges(ids: s.newBadges)],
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
                    child: OutlinedButton.icon(onPressed: _shareImage, icon: const Icon(Icons.share), label: const Text('شارك نتيجتك')),
                  ),
                ],
              ),
              if (_challengeLink != null) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _challengeFriend,
                  icon: const Icon(Icons.sports_kabaddi),
                  label: const Text('تحدَّ صديقًا بالأسئلة نفسها'),
                ),
              ],
              const SizedBox(height: 8),
              TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('العودة')),
              if (mistakes.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('راجع ما فاتك (${mistakes.length})', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text('كل خطأ فائدة جديدة، وتُحفظ في دفتر فوائدك.', style: theme.textTheme.bodySmall),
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

class _ChallengeResult extends StatelessWidget {
  const _ChallengeResult({required this.me, required this.opponent});
  final RoundSummary me;
  final ChallengeScore opponent;

  @override
  Widget build(BuildContext context) {
    final won = me.score > opponent.score;
    final tie = me.score == opponent.score;
    final verdict = tie ? 'تعادل! ما شاء الله' : (won ? 'تفوّقت على ${opponent.name}' : '${opponent.name} تفوّق هذه المرة');
    Widget side(String name, int score, int correct, bool highlight) => Expanded(
      child: Column(
        children: [
          Text(
            name,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            '$score',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: highlight ? BrandColors.olive : BrandColors.muted),
          ),
          Text('$correct من ${me.total}', style: const TextStyle(fontSize: 13, color: BrandColors.muted)),
        ],
      ),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(won || tie ? Icons.emoji_events : Icons.handshake, color: BrandColors.gold),
                const SizedBox(width: 8),
                Expanded(child: Text(verdict, style: Theme.of(context).textTheme.titleMedium)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                side('أنت', me.score, me.correct, won || tie),
                const Text('×', style: TextStyle(fontSize: 22, color: BrandColors.muted)),
                side(opponent.name, opponent.score, opponent.correct, !won || tie),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NewBadges extends StatelessWidget {
  const _NewBadges({required this.ids});
  final List<String> ids;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: const Color(0xFFF6EBD2), borderRadius: BorderRadius.circular(16)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(ids.length == 1 ? 'شارة جديدة!' : 'شارات جديدة!', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final id in ids)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: BrandColors.goldBright,
                  child: Icon(badgeIcon(id), color: BrandColors.oliveDark),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(badgeInfo[id]?.$1 ?? id, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      Text(badgeInfo[id]?.$2 ?? '', style: const TextStyle(fontSize: 13, color: BrandColors.muted)),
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
          QuranText(item.benefit, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 4),
          Text('المصدر: ${item.sourceText}', style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
