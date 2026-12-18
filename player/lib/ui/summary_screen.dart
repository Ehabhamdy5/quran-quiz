import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/game_api.dart';
import '../data/local_store.dart';
import '../data/models.dart';
import 'brand.dart';
import 'extras.dart';
import 'ornaments.dart';
import 'round_screen.dart';
import 'share_sheet.dart';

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
  final _storyKey = GlobalKey();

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

  Future<void> _shareResult() => showShareSheet(context, title: 'شارك نتيجتك', text: _shareText, image: _storyImage);

  /// بطاقة بمقاس الستوري (1080×1920): تُرسم خارج الشاشة لحظة المشاركة ثم تُلتقط.
  Future<Uint8List?> _storyImage() async {
    final overlay = Overlay.of(context);
    final s = widget.summary;
    final best = widget.review.where((r) => r.benefit.trim().isNotEmpty).toList();
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: 0,
        top: 0,
        child: Transform.translate(
          offset: const Offset(-6000, 0),
          child: RepaintBoundary(
            key: _storyKey,
            child: StoryCard(
              summary: s,
              category: s.kind == 'daily' ? 'تحدي اليوم' : categoryNames[widget.categoryId],
              benefit: best.isEmpty ? null : (best.firstWhere((r) => r.isCorrect, orElse: () => best.first)).benefit,
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 60));
      final png = await captureBoundary(_storyKey, pixelRatio: 3);
      return png == null ? null : Uint8List.fromList(png);
    } finally {
      entry.remove();
    }
  }

  Future<void> _challengeFriend() {
    final s = widget.summary;
    return showShareSheet(
      context,
      title: 'تحدَّ صديقًا',
      text:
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
    final tier = medalFor(s.correct, s.total);
    final byCategory = <int, (int, int)>{};
    for (final r in widget.review) {
      if (r.categoryId == null) continue;
      final (ok, all) = byCategory[r.categoryId!] ?? (0, 0);
      byCategory[r.categoryId!] = (ok + (r.isCorrect ? 1 : 0), all + 1);
    }
    final mistakes = widget.review.where((r) => !r.isCorrect).toList();
    final isRecord = s.kind == 'normal' && _recorded && (_previousBest == null || s.score > _previousBest!) && s.score > 0;
    final title = switch (s.kind) {
      'daily' => 'نتيجة تحدي اليوم',
      'challenge' => 'نتيجة التحدي',
      _ => 'نتيجة الجولة',
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(tooltip: 'العودة إلى الرئيسية', icon: const BackButtonIcon(), onPressed: () => Navigator.of(context).pop()),
      ),
      body: SafeArea(
        child: Readable(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Stack(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                        child: Column(
                          children: [
                            if (tier == MedalTier.none)
                              _ScoreRing(ratio: ratio, score: s.score)
                            else
                              _MedalScore(tier: tier, score: s.score),
                            const SizedBox(height: 12),
                            Text(_rating(s.correct, s.total), style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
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
                                if (tier != MedalTier.none) _Pill(icon: Icons.military_tech, text: _medalName(tier)),
                                if (isRecord && _previousBest != null)
                                  _Pill(icon: Icons.emoji_events, text: 'رقم قياسي جديد! السابق: $_previousBest')
                                else if (s.kind == 'normal' && _previousBest != null)
                                  _Pill(icon: Icons.history, text: 'أفضل نتيجة لك: $_previousBest', muted: true),
                                if (s.dayStreak >= 2) _Pill(icon: Icons.local_fire_department, text: '${s.dayStreak} أيام متتالية'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (tier == MedalTier.gold) const Positioned.fill(child: ConfettiBurst()),
                ],
              ),
              if (byCategory.length >= 2) ...[const SizedBox(height: 12), _CategoryBreakdown(rows: byCategory)],
              if (s.opponent != null) ...[const SizedBox(height: 12), _ChallengeResult(me: s, opponent: s.opponent!)],
              if (s.newBadges.isNotEmpty) ...[const SizedBox(height: 12), _NewBadges(ids: s.newBadges)],
              if (s.promotedTo != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: BrandColors.correctTint,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: BrandColors.olive.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.military_tech, color: BrandColors.gold, size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'بارك الله فيك، انتقلت إلى المستوى «${levelNames[s.promotedTo] ?? s.promotedTo}»',
                          style: TextStyle(color: BrandColors.deepGreen, fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              // مخرج أساسي واحد، والمشاركة والتحدي خياران ثانويان أصغر، والعودة بسهم الرجوع أعلى الشاشة.
              if (widget.api != null)
                FilledButton.icon(onPressed: _replay, icon: const Icon(Icons.replay), label: const Text('جولة أخرى'))
              else
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.home_outlined),
                  label: const Text('العودة إلى الرئيسية'),
                ),
              const SizedBox(height: 6),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                children: [
                  TextButton.icon(onPressed: _shareResult, icon: const Icon(Icons.share, size: 20), label: const Text('شارك نتيجتك')),
                  if (_challengeLink != null)
                    TextButton.icon(
                      onPressed: _challengeFriend,
                      icon: const Icon(Icons.sports_kabaddi, size: 20),
                      label: const Text('تحدَّ صديقًا بالأسئلة نفسها'),
                    ),
                ],
              ),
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
          Text('$correct من ${me.total}', style: Theme.of(context).textTheme.bodySmall),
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
                Text('×', style: TextStyle(fontSize: 22, color: BrandColors.muted)),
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
    decoration: BoxDecoration(color: BrandColors.goldTint, borderRadius: BorderRadius.circular(16)),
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
                      Text(badgeInfo[id]?.$2 ?? '', style: Theme.of(context).textTheme.bodySmall),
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

/// رسالة بحسب الدقة، تتنوع داخل كل درجة حتى لا تتكرر الجملة نفسها كل مرة.
String _rating(int correct, int total) {
  final ratio = total == 0 ? 0.0 : correct / total;
  final pick = correct + total;
  List<String> pool;
  if (ratio >= 1) {
    pool = ['ممتاز! أحسنت كل الإحسان', 'جولة كاملة، ما شاء الله تبارك الله', 'علامة كاملة، زادك الله علمًا وفهمًا'];
  } else if (ratio >= 0.8) {
    pool = ['رائع، بارك الله فيك', 'أداء متقن، ما شاء الله', 'قريب من الكمال، واصل'];
  } else if (ratio >= 0.6) {
    pool = ['جيد جدًّا، واصل', 'أحسنت، والتالية أجمل بإذن الله', 'تقدّم طيب، راجع ما فاتك'];
  } else if (ratio >= 0.4) {
    pool = ['بداية طيبة، والمراجعة تزيدك', 'نصف الطريق، والفوائد أدناه تكمله', 'جيد، وفي دفترك فوائد تنتظرك'];
  } else if (correct > 0) {
    pool = ['كل جولة تزيدك علمًا، حاول مرة أخرى', 'خطوة أولى، والفوائد أدناه مكسب', 'لا بأس، راجع الفوائد وأعد المحاولة'];
  } else {
    pool = ['لم تُصب هذه المرة، لكن الفوائد كلها لك', 'البداية أصعب ما في الطريق، أعد المحاولة'];
  }
  return pool[pick % pool.length];
}

String _medalName(MedalTier t) => switch (t) {
  MedalTier.gold => 'ميدالية ذهبية',
  MedalTier.silver => 'ميدالية فضية',
  MedalTier.bronze => 'ميدالية برونزية',
  MedalTier.none => '',
};

/// الميدالية والنقاط في وسطها تعدّ من الصفر.
class _MedalScore extends StatelessWidget {
  const _MedalScore({required this.tier, required this.score});
  final MedalTier tier;
  final int score;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'نتيجتك $score نقطة، ${_medalName(tier)}',
    excludeSemantics: true,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutBack,
      builder: (context, t, _) => Transform.scale(
        scale: 0.7 + 0.3 * t.clamp(0, 1.1),
        child: Medal(
          tier: tier,
          size: 150,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${(score * t.clamp(0, 1)).round()}',
                style: TextStyle(fontFamily: brandFontFamily, fontSize: 38, fontWeight: FontWeight.w800, color: Colors.white, height: 1.1),
              ),
              Text(
                'نقطة',
                style: TextStyle(fontFamily: brandFontFamily, fontSize: 13, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// أداء الجولة المختلطة حسب التصنيف.
class _CategoryBreakdown extends StatelessWidget {
  const _CategoryBreakdown({required this.rows});
  final Map<int, (int, int)> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sorted = rows.entries.toList()..sort((a, b) => (a.value.$1 / a.value.$2).compareTo(b.value.$1 / b.value.$2));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('أداؤك حسب التصنيف', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('الأضعف أولًا، لتعرف أين تبدأ المراجعة.', style: theme.textTheme.bodySmall),
            for (final e in sorted)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    CategoryMedallion(categoryId: e.key, size: 28),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 104,
                      child: Text(categoryNames[e.key] ?? '', style: theme.textTheme.bodyMedium, overflow: TextOverflow.ellipsis),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: e.value.$1 / e.value.$2,
                          minHeight: 8,
                          color: categoryAccent(e.key),
                          backgroundColor: BrandColors.border,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${e.value.$1}/${e.value.$2}', style: theme.textTheme.labelMedium),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// بطاقة المشاركة بمقاس الستوري: 360×640 منطقيًّا، تُلتقط ×3.
class StoryCard extends StatelessWidget {
  const StoryCard({super.key, required this.summary, this.category, this.benefit});
  final RoundSummary summary;
  final String? category;
  final String? benefit;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final tier = medalFor(s.correct, s.total);
    const white = TextStyle(color: Colors.white);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          width: 360,
          height: 640,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF6E8240), Color(0xFF3F4B26)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: CustomPaint(
            painter: _StoryPattern(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 40, 28, 32),
              child: Column(
                children: [
                  const BrandMark(size: 54, color: Colors.white),
                  const SizedBox(height: 10),
                  Text(
                    'اختبر معلوماتك القرآنية',
                    style: white.copyWith(fontFamily: brandFontFamily, fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  Text('مركز تفسير للدراسات القرآنية', style: white.copyWith(fontFamily: brandFontFamily, fontSize: 13)),
                  const Spacer(),
                  Medal(
                    tier: tier == MedalTier.none ? MedalTier.bronze : tier,
                    size: 150,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${s.score}',
                          style: white.copyWith(fontFamily: brandFontFamily, fontSize: 40, fontWeight: FontWeight.w800, height: 1.1),
                        ),
                        Text('نقطة', style: white.copyWith(fontFamily: brandFontFamily, fontSize: 13)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${s.correct} من ${s.total} إجابات صحيحة',
                    style: white.copyWith(fontFamily: brandFontFamily, fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  if (category != null)
                    Text(
                      category!,
                      style: TextStyle(fontFamily: brandFontFamily, fontSize: 15, color: const Color(0xFFF3DC7A)),
                    ),
                  const Spacer(),
                  if (benefit != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFC9A227).withValues(alpha: 0.7)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'فائدة من جولتي',
                            style: TextStyle(fontFamily: brandFontFamily, fontSize: 13, color: const Color(0xFFF3DC7A)),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            benefit!,
                            textAlign: TextAlign.center,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: white.copyWith(fontFamily: brandFontFamily, fontSize: 15, height: 1.6),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),
                  Text('جرّبها: ehabhamdy5.github.io/quran-quiz', style: white.copyWith(fontFamily: brandFontFamily, fontSize: 12.5)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StoryPattern extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.05);
    for (var y = 0.0; y < size.height + 60; y += 60) {
      for (var x = 0.0; x < size.width + 60; x += 60) {
        drawStar(canvas, Offset(x + ((y / 60).round().isOdd ? 30 : 0), y), 14, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_StoryPattern old) => false;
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
    decoration: BoxDecoration(color: muted ? BrandColors.cream : BrandColors.goldTint, borderRadius: BorderRadius.circular(24)),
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
