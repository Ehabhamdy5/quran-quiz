import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/game_api.dart';
import '../data/models.dart';
import 'brand.dart';
import 'extras.dart';
import 'media_view.dart';
import 'ornaments.dart';
import 'question_view.dart';
import 'report_dialog.dart';
import 'summary_screen.dart';

/// جولة كاملة: سؤال بعدّاد، ثم كشف الإجابة في مكانها مع الفائدة، حتى الملخص.
class RoundScreen extends StatefulWidget {
  const RoundScreen({super.key, required this.api, required this.categoryId, this.kind = 'normal', this.challengeId});
  final GameApi api;
  final int? categoryId;

  /// normal | daily | challenge
  final String kind;

  /// جولة المصدر في تحدي صديق.
  final String? challengeId;

  @override
  State<RoundScreen> createState() => _RoundScreenState();
}

class _RoundScreenState extends State<RoundScreen> {
  RoundStart? _round;
  ShownQuestion? _question;
  AnswerResult? _result;
  Object? _chosen;
  String? _error;
  bool _sending = false;
  bool _finished = false;
  int _position = 1;
  double _remaining = 0;
  double _delay = 0;
  int _streak = 0;
  final _saved = <String>{};
  Timer? _timer;
  final _review = <ReviewItem>[];

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _guard(Future<void> Function() f) async {
    try {
      await f();
    } on GameException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _start() => _guard(() async {
    final round = switch (widget.kind) {
      'daily' => await widget.api.startDailyRound(),
      'challenge' => await widget.api.startChallenge(widget.challengeId!),
      _ => await widget.api.startRound(widget.categoryId),
    };
    setState(() => _round = round);
    await _show();
  });

  Future<void> _show() => _guard(() async {
    final q = await widget.api.showQuestion(_round!.roundId, _position);
    setState(() {
      _question = q;
      _result = null;
      _chosen = null;
      _delay = q.timerDelay.toDouble();
      _remaining = q.timeLimit.toDouble();
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
  });

  void _tick() {
    if (!mounted || _result != null || _sending) return;
    final before = _remaining.ceil();
    setState(() {
      if (_delay > 0) {
        _delay = (_delay - 0.1).clamp(0, double.infinity);
      } else {
        _remaining = (_remaining - 0.1).clamp(0, double.infinity);
      }
    });
    // تكة خفيفة في الثواني الثلاث الأخيرة.
    if (_delay == 0 && _remaining.ceil() != before && before <= 3 && before > 0) {
      HapticFeedback.selectionClick();
      Sfx.tick();
    }
    if (_delay == 0 && _remaining == 0) _submit(null);
  }

  Future<void> _submit(Object? answer) async {
    if (_sending || _result != null) return;
    _timer?.cancel();
    setState(() {
      _sending = true;
      _chosen = answer is List ? null : answer;
    });
    await _guard(() async {
      final r = await widget.api.answer(_round!.roundId, _position, answer);
      final q = _question!;
      _review.add(
        ReviewItem(
          prompt: q.prompt,
          isCorrect: r.isCorrect,
          timedOut: r.timedOut,
          correctText: r.correctText(q.type),
          benefit: r.benefit,
          sourceText: r.sourceText,
          categoryId: q.categoryId,
        ),
      );
      if (r.isCorrect) {
        HapticFeedback.lightImpact();
        Sfx.correct();
      } else {
        HapticFeedback.mediumImpact();
        Sfx.wrong();
      }
      setState(() {
        _result = r;
        _streak = r.streak;
      });
    });
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _next() async {
    if (_result!.isLast) {
      await _guard(() async {
        final summary = await widget.api.finishRound(_round!.roundId);
        _finished = true;
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => SummaryScreen(summary: summary, review: List.of(_review), api: widget.api, categoryId: widget.categoryId),
          ),
        );
      });
    } else {
      _position++;
      await _show();
    }
  }

  Future<bool> _confirmExit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('الخروج من الجولة؟'),
        content: const Text('ستُفقد نتيجة هذه الجولة ولن تُحسب في لوحة المتصدرين.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('متابعة اللعب')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: BrandColors.wrong),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  String get _roundTitle => switch (widget.kind) {
    'daily' => 'تحدي اليوم',
    'challenge' => 'تحدي صديق',
    _ => 'جولة جديدة',
  };

  @override
  Widget build(BuildContext context) {
    final q = _question;
    final inProgress = q != null && _error == null && !_finished;
    return PopScope(
      canPop: !inProgress,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmExit()) {
          _finished = true;
          navigator.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(tooltip: 'خروج من الجولة', icon: const Icon(Icons.close), onPressed: () => Navigator.of(context).maybePop()),
          title: Text(
            q == null
                ? _roundTitle
                : '${widget.kind == 'normal' || MediaQuery.sizeOf(context).width < 420 ? '' : '$_roundTitle · '}السؤال ${q.position} من ${q.questionCount}',
          ),
          actions: [
            if (q != null)
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  _ScoreBadge(score: _result?.score ?? q.score, streak: _streak),
                  if (_result != null && _result!.isCorrect && _result!.points > 0)
                    PositionedDirectional(
                      top: 30,
                      end: 0,
                      child: FloatingPoints(key: ValueKey('pts-${q.questionId}'), points: _result!.points),
                    ),
                ],
              ),
            const SizedBox(width: 12),
          ],
        ),
        bottomNavigationBar: q == null || _error != null ? null : _footer(q, _result),
        body: SafeArea(
          child: _error != null
              ? _ErrorView(message: _error!)
              : q == null
              ? const _LoadingRound()
              : PatternBackground(
                  child: Readable(
                    // قبل الإجابة يتوسط السؤال المساحة بدل أن يترك نصفها السفلي فارغًا؛ وبعدها يُقرأ من الأعلى.
                    child: _result == null && q.media == null
                        ? Builder(
                            builder: (context) {
                              final parts = _body(q);
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: parts.first),
                                  Expanded(
                                    child: LayoutBuilder(
                                      builder: (context, box) => SingleChildScrollView(
                                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(minHeight: (box.maxHeight - 32).clamp(0, double.infinity)),
                                          child: Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            crossAxisAlignment: CrossAxisAlignment.stretch,
                                            children: parts.sublist(1),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          )
                        : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: _body(q)),
                  ),
                ),
        ),
      ),
    );
  }

  String _chipLabel(ShownQuestion q) => categoryNames[q.categoryId ?? widget.categoryId] ?? _roundTitle;

  List<Widget> _body(ShownQuestion q) {
    final theme = Theme.of(context);
    final r = _result;
    final correct = r == null ? null : (r.correctAnswer is num ? (r.correctAnswer as num).toInt() : r.correctAnswer);
    final split = splitAyah(q.prompt);
    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: CategoryChip(label: _chipLabel(q), categoryId: q.categoryId ?? widget.categoryId),
          ),
          const SizedBox(width: 12),
          if (r == null)
            _delay > 0
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.play_circle_outline, color: BrandColors.muted),
                      const SizedBox(width: 6),
                      Text('شاهد اللقطة أولًا', style: theme.textTheme.bodySmall),
                    ],
                  )
                : TimerRing(remaining: _remaining, total: q.timeLimit.toDouble()),
        ],
      ),
      const SizedBox(height: 14),
      if (r != null) ...[
        SlideIn(
          key: ValueKey('v-${q.questionId}'),
          child: _Verdict(result: r),
        ),
        const SizedBox(height: 14),
      ],
      if (split.ayah != null) ...[
        AyahFrame(ayah: split.ayah!, surah: q.surah, ayahNumber: q.ayah, compact: r != null),
        const SizedBox(height: 16),
        QuranText(split.question, style: r == null ? theme.textTheme.titleLarge : theme.textTheme.titleMedium),
      ] else
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: QuranText(split.question, style: r == null ? theme.textTheme.titleLarge : theme.textTheme.titleMedium),
          ),
        ),
      const SizedBox(height: 16),
      if (q.media != null && r == null) ...[MediaView(q.media!, key: ValueKey('q-${q.questionId}')), const SizedBox(height: 16)],
      AnswerInput(
        key: ValueKey(q.questionId),
        type: q.type,
        options: q.options,
        enabled: !_sending && r == null,
        chosen: _chosen,
        correctAnswer: correct,
        revealed: r != null,
        onAnswer: _submit,
      ),
      if (_sending)
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 8),
              Text('يُحسب...'),
            ],
          ),
        ),
      if (r != null) ..._revealPart(q, r),
    ];
  }

  /// أسفل الشاشة دائمًا: تقدّم الجولة والتتابع، ثم زرّا الانتقال والإبلاغ بعد الإجابة.
  Widget _footer(ShownQuestion q, AnswerResult? r) => Material(
    color: BrandColors.cream,
    elevation: 8,
    child: SafeArea(
      top: false,
      child: Readable(
        shrinkHeight: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _SegmentedProgress(total: q.questionCount, current: q.position, history: _review),
                  ),
                  if (_streak >= 1) ...[const SizedBox(width: 12), _StreakPill(streak: _streak)],
                ],
              ),
              if (r == null) ...[
                const SizedBox(height: 8),
                Text(
                  q.type == 'ordering' ? 'رتّب ثم أكّد قبل انتهاء الوقت' : 'اختر إجابتك قبل انتهاء الوقت',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ] else ...[
                const SizedBox(height: 10),
                _actions(q, r),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  Widget _actions(ShownQuestion q, AnswerResult r) => Row(
    children: [
      Expanded(
        child: FilledButton.icon(
          onPressed: _next,
          icon: Icon(r.isLast ? Icons.emoji_events : Icons.arrow_forward),
          label: Text(r.isLast ? 'عرض النتيجة' : 'السؤال التالي'),
        ),
      ),
      const SizedBox(width: 8),
      IconButton.outlined(
        tooltip: 'إبلاغ عن خطأ في هذا السؤال',
        onPressed: () => showReportDialog(context, widget.api, q.questionId),
        icon: const Icon(Icons.flag_outlined),
        style: IconButton.styleFrom(
          minimumSize: const Size(minTouch + 4, minTouch + 4),
          side: BorderSide(color: BrandColors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    ],
  );

  Future<void> _toggleSave(String questionId) async {
    final saving = !_saved.contains(questionId);
    setState(() => saving ? _saved.add(questionId) : _saved.remove(questionId));
    try {
      await widget.api.saveBenefit(questionId, saved: saving);
    } on GameException catch (e) {
      if (!mounted) return;
      setState(() => saving ? _saved.remove(questionId) : _saved.add(questionId));
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  List<Widget> _revealPart(ShownQuestion q, AnswerResult r) {
    final theme = Theme.of(context);
    return [
      if (q.type == 'ordering') ...[
        Text('الترتيب الصحيح', style: theme.textTheme.titleSmall),
        Text(r.correctText(q.type), style: theme.textTheme.bodyLarge),
        const SizedBox(height: 12),
      ],
      _BenefitCard(benefit: r.benefit, source: r.sourceText, saved: _saved.contains(q.questionId), onSave: () => _toggleSave(q.questionId)),
      if (q.surah != null && q.ayah != null) ...[
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => launchUrl(Uri.parse('https://quran.com/${q.surah}/${q.ayah}'), mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.menu_book_outlined, size: 20),
            label: Text('اقرأ الآية في المصحف (${surahName(q.surah)}: ${q.ayah})'),
          ),
        ),
      ],
      if (r.media != null) ...[
        const SizedBox(height: 16),
        Text('شرح مرئي (يمكن تخطيه)', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        MediaView(r.media!, key: ValueKey('a-${q.questionId}'), autoPlay: false),
      ],
      const SizedBox(height: 8),
    ];
  }
}

/// سطر يلخّص إجابة سؤال، يُعرض في مراجعة الأخطاء بعد الجولة.
class ReviewItem {
  const ReviewItem({
    required this.prompt,
    required this.isCorrect,
    required this.timedOut,
    required this.correctText,
    required this.benefit,
    required this.sourceText,
    this.categoryId,
  });
  final String prompt;
  final bool isCorrect;
  final bool timedOut;
  final String correctText;
  final String benefit;
  final String sourceText;
  final int? categoryId;
}

class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge({required this.score, required this.streak});
  final int score;
  final int streak;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'نقاطك $score${streak >= 2 ? '، تتابع $streak' : ''}',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (streak >= 2) ...[
          const Icon(Icons.local_fire_department, color: BrandColors.warning, size: 20),
          Text(
            '$streak',
            style: const TextStyle(fontWeight: FontWeight.w700, color: BrandColors.warning),
          ),
          const SizedBox(width: 10),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: BrandColors.oliveDark, borderRadius: BorderRadius.circular(20)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.star_rounded, color: BrandColors.goldBright, size: 18),
              const SizedBox(width: 4),
              Text(
                '$score نقطة',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// شريط من أجزاء بعدد أسئلة الجولة: الماضي ملوّن بنتيجته، والحالي مميز.
class _SegmentedProgress extends StatelessWidget {
  const _SegmentedProgress({required this.total, required this.current, required this.history});
  final int total;
  final int current;
  final List<ReviewItem> history;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'السؤال $current من $total',
    excludeSemantics: true,
    child: Row(
      children: [
        for (var i = 0; i < total; i++) ...[
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 8,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: i < history.length
                    ? (history[i].isCorrect ? BrandColors.correct : BrandColors.wrong)
                    : i == current - 1
                    ? BrandColors.olive
                    : BrandColors.border,
              ),
            ),
          ),
          if (i < total - 1) const SizedBox(width: 4),
        ],
      ],
    ),
  );
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.result});
  final AnswerResult result;

  @override
  Widget build(BuildContext context) {
    final r = result;
    final ok = r.isCorrect;
    final title = ok ? 'إجابة صحيحة: ${r.points} نقطة' : (r.timedOut ? 'انتهى الوقت' : 'إجابة غير صحيحة');
    final note = ok
        ? (r.streak >= 3 ? 'تتابع ${r.streak} إجابات صحيحة' : _praise[r.points % _praise.length])
        : 'لا خصم على الخطأ، والفائدة مكسب.';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: ok ? BrandColors.correct : BrandColors.wrong, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(ok ? Icons.check_circle : (r.timedOut ? Icons.timer_off : Icons.cancel), color: Colors.white, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                ),
                Text(note, style: const TextStyle(color: Colors.white, fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _praise = ['أحسنت، بارك الله فيك', 'إجابة موفّقة', 'ما شاء الله', 'زادك الله علمًا'];

class _BenefitCard extends StatelessWidget {
  const _BenefitCard({required this.benefit, required this.source, required this.saved, required this.onSave});
  final String benefit;
  final String source;
  final bool saved;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 14),
      decoration: BoxDecoration(
        color: BrandColors.paper,
        borderRadius: BorderRadius.circular(16),
        border: BorderDirectional(start: BorderSide(color: BrandColors.gold, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: BrandColors.goldTint,
                child: Icon(Icons.lightbulb, color: BrandColors.gold, size: 18),
              ),
              const SizedBox(width: 8),
              Text('فائدة', style: theme.textTheme.titleSmall),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: TextButton.icon(
                      onPressed: onSave,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        textStyle: TextStyle(fontFamily: brandFontFamily, fontSize: 13.5, fontWeight: FontWeight.w700),
                      ),
                      icon: Icon(saved ? Icons.bookmark : Icons.bookmark_add_outlined, size: 19),
                      label: Text(saved ? 'في دفترك' : 'أضف إلى دفتري'),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          QuranText(benefit, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: BrandColors.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: BrandColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.auto_stories_outlined, size: 16, color: BrandColors.muted),
                const SizedBox(width: 6),
                Expanded(child: Text('المصدر: $source', style: theme.textTheme.bodySmall)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// التتابع أسفل الشاشة: لهب ينبض حين يزيد.
class _StreakPill extends StatelessWidget {
  const _StreakPill({required this.streak});
  final int streak;

  @override
  Widget build(BuildContext context) {
    final hot = streak >= 2;
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: hot ? BrandColors.warning.withValues(alpha: 0.15) : BrandColors.border.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.local_fire_department, size: 18, color: hot ? BrandColors.warning : BrandColors.muted),
          const SizedBox(width: 4),
          Text(
            'تتابع $streak',
            style: TextStyle(
              fontFamily: brandFontFamily,
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: hot ? BrandColors.warning : BrandColors.muted,
            ),
          ),
        ],
      ),
    );
    return Semantics(
      label: 'تتابع $streak إجابات صحيحة',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        key: ValueKey(streak),
        tween: Tween(begin: hot ? 1.25 : 1, end: 1),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutBack,
        builder: (_, s, c) => Transform.scale(scale: s, child: c),
        child: pill,
      ),
    );
  }
}

class _LoadingRound extends StatelessWidget {
  const _LoadingRound();

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const BrandMark(size: 64),
        const SizedBox(height: 16),
        Text('جارٍ تجهيز الأسئلة...', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        const SizedBox(width: 160, child: LinearProgressIndicator()),
      ],
    ),
  );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.wifi_off, size: 48, color: BrandColors.muted),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('العودة')),
        ],
      ),
    ),
  );
}
