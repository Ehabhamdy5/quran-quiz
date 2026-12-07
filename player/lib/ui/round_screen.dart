import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/game_api.dart';
import '../data/models.dart';
import 'brand.dart';
import 'extras.dart';
import 'media_view.dart';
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
        ),
      );
      if (r.isCorrect) {
        HapticFeedback.lightImpact();
        Sfx.correct();
      } else {
        HapticFeedback.mediumImpact();
        Sfx.wrong();
      }
      setState(() => _result = r);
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
            if (q != null) _ScoreBadge(score: _result?.score ?? q.score, streak: _result?.streak ?? 0),
            const SizedBox(width: 12),
          ],
        ),
        bottomNavigationBar: _result == null || _error != null ? null : _actions(q!, _result!),
        body: SafeArea(
          child: _error != null
              ? _ErrorView(message: _error!)
              : q == null
              ? const _LoadingRound()
              : Readable(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      _SegmentedProgress(total: q.questionCount, current: q.position, history: _review),
                      const SizedBox(height: 16),
                      ..._body(q),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  List<Widget> _body(ShownQuestion q) {
    final theme = Theme.of(context);
    final r = _result;
    final correct = r == null ? null : (r.correctAnswer is num ? (r.correctAnswer as num).toInt() : r.correctAnswer);
    return [
      if (r == null) _TimerBar(delay: _delay, remaining: _remaining, total: q.timeLimit.toDouble()),
      if (r != null) _Verdict(result: r),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: QuranText(q.prompt, style: r == null ? theme.textTheme.titleLarge : theme.textTheme.titleMedium),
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

  /// زرّا الانتقال والإبلاغ ثابتان أسفل الشاشة بعد الإجابة، فلا يحتاج اللاعب إلى التمرير.
  Widget _actions(ShownQuestion q, AnswerResult r) => Material(
    color: BrandColors.cream,
    elevation: 8,
    child: SafeArea(
      top: false,
      child: Readable(
        shrinkHeight: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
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
                  side: const BorderSide(color: BrandColors.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  List<Widget> _revealPart(ShownQuestion q, AnswerResult r) {
    final theme = Theme.of(context);
    return [
      if (q.type == 'ordering') ...[
        Text('الترتيب الصحيح', style: theme.textTheme.titleSmall),
        Text(r.correctText(q.type), style: theme.textTheme.bodyLarge),
        const SizedBox(height: 12),
      ],
      _BenefitCard(benefit: r.benefit, source: r.sourceText),
      if (r.media != null) ...[
        const SizedBox(height: 16),
        Text('شرح مرئي (يمكن تخطيه)', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        MediaView(r.media!, key: ValueKey('a-${q.questionId}')),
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
  });
  final String prompt;
  final bool isCorrect;
  final bool timedOut;
  final String correctText;
  final String benefit;
  final String sourceText;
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
              const Icon(Icons.star_rounded, color: BrandColors.goldBright, size: 18),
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

/// عدّاد الوقت: يتحول برتقاليًّا عند عشر ثوانٍ وأحمر عند خمس.
class _TimerBar extends StatelessWidget {
  const _TimerBar({required this.delay, required this.remaining, required this.total});
  final double delay;
  final double remaining;
  final double total;

  @override
  Widget build(BuildContext context) {
    if (delay > 0) {
      return Row(
        children: [
          const Icon(Icons.play_circle_outline, color: BrandColors.muted),
          const SizedBox(width: 8),
          Text('شاهد اللقطة، ثم يبدأ العدّاد', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: BrandColors.muted)),
        ],
      );
    }
    final seconds = remaining.ceil();
    final color = seconds <= 5 ? BrandColors.wrong : (seconds <= 10 ? BrandColors.warning : BrandColors.olive);
    return Semantics(
      label: 'بقي $seconds ثانية',
      excludeSemantics: true,
      child: Row(
        children: [
          Icon(Icons.timer_outlined, color: color, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : remaining / total,
                minHeight: 10,
                color: color,
                backgroundColor: BrandColors.border,
              ),
            ),
          ),
          const SizedBox(width: 10),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: TextStyle(fontFamily: brandFontFamily, fontSize: seconds <= 5 ? 20 : 17, fontWeight: FontWeight.w700, color: color),
            child: Text('$seconds ثانية'),
          ),
        ],
      ),
    );
  }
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
        : 'لا خصم على الخطأ، والفائدة أدناه مكسب.';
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
  const _BenefitCard({required this.benefit, required this.source});
  final String benefit;
  final String source;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BrandColors.paper,
        borderRadius: BorderRadius.circular(16),
        border: const BorderDirectional(start: BorderSide(color: BrandColors.gold, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lightbulb_outline, color: BrandColors.gold),
              const SizedBox(width: 6),
              Text('فائدة', style: theme.textTheme.titleSmall),
            ],
          ),
          const SizedBox(height: 6),
          QuranText(benefit, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 8),
          Text('المصدر: $source', style: theme.textTheme.bodySmall),
        ],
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
          const Icon(Icons.wifi_off, size: 48, color: BrandColors.muted),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('العودة')),
        ],
      ),
    ),
  );
}
