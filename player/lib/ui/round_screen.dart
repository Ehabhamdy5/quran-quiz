import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../data/game_api.dart';
import '../data/models.dart';
import 'avatars.dart';
import 'brand.dart';
import 'extras.dart';
import 'media_view.dart';
import 'ornaments.dart';
import 'question_view.dart';
import 'report_dialog.dart';
import 'round_chrome.dart';
import '../data/local_store.dart';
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
  Player? _player;
  int? _best;
  Timer? _timer;
  final _review = <ReviewItem>[];

  @override
  void initState() {
    super.initState();
    _start();
    _loadPlayer();
  }

  /// صورة اللاعب ومستواه وأفضل نتيجة له، لخانات الشاشة؛ لا تعطّل الجولة إن تعذّرت.
  Future<void> _loadPlayer() async {
    try {
      final p = await widget.api.currentPlayer();
      if (mounted) setState(() => _player = p);
    } catch (_) {}
    try {
      final best = (await LocalStore.open()).best(widget.categoryId);
      if (mounted) setState(() => _best = best);
    } catch (_) {}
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
      builder: (context) => PointerInterceptor(
        child: AlertDialog(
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
        bottomNavigationBar: q == null || _error != null ? null : _footer(q, _result),
        body: _error != null
            ? SafeArea(child: _ErrorView(message: _error!))
            : q == null
            ? const SafeArea(child: _LoadingRound())
            : RoundBackdrop(
                child: SafeArea(
                  bottom: false,
                  child: Readable(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(padding: const EdgeInsets.fromLTRB(10, 6, 10, 0), child: _header(q)),
                        Padding(
                          padding: EdgeInsets.fromLTRB(40, compactRound(context) ? 4 : 12, 40, 0),
                          child: StarProgress(total: q.questionCount, current: q.position),
                        ),
                        Expanded(
                          // قبل الإجابة يتوسط السؤال المساحة؛ وبعدها يُقرأ من الأعلى مع الفائدة.
                          child: _result == null && q.media == null && q.type != 'ordering'
                              // السؤال وخياراته كاملة على الشاشة دائمًا: إن طال النص صُغّرت الكتلة كلها قليلًا بدل أن يختفي خيار.
                              ? LayoutBuilder(
                                  builder: (context, box) => Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: SizedBox(
                                        width: (box.maxWidth - 32).clamp(0, double.infinity),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: _body(q),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : _result == null && q.media == null
                              ? LayoutBuilder(
                                  builder: (context, box) => SingleChildScrollView(
                                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(minHeight: (box.maxHeight - 20).clamp(0, double.infinity)),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: _body(q),
                                      ),
                                    ),
                                  ),
                                )
                              : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: _body(q)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _header(ShownQuestion q) {
    final p = _player;
    final r = _result;
    return RoundHeader(
      title: 'السؤال ${q.position} من ${q.questionCount}',
      score: r?.score ?? q.score,
      streak: _streak,
      level: p == null ? null : levelNames[p.level],
      onClose: () => Navigator.of(context).maybePop(),
      avatar: PlayerAvatar(
        name: p?.name ?? '',
        avatar: p?.avatar,
        photoUrl: p?.photoPath == null ? null : widget.api.photoUrl(p!.photoPath!),
        size: 44,
      ),
      floating: r != null && r.isCorrect && r.points > 0 ? FloatingPoints(key: ValueKey('pts-${q.questionId}'), points: r.points) : null,
    );
  }

  /// شارة الإطار: التصنيف، ومعه نوع الجولة في تحدي اليوم وتحدي الصديق.
  String _chipLabel(ShownQuestion q) {
    final cat = categoryNames[q.categoryId ?? widget.categoryId];
    if (widget.kind == 'normal') return cat ?? _roundTitle;
    return cat == null ? _roundTitle : '$_roundTitle · $cat';
  }

  List<Widget> _body(ShownQuestion q) {
    final theme = Theme.of(context);
    final r = _result;
    final correct = r == null ? null : (r.correctAnswer is num ? (r.correctAnswer as num).toInt() : r.correctAnswer);
    final cat = q.categoryId ?? widget.categoryId;
    final where = surahName(q.surah);
    return [
      if (r != null) ...[
        const SizedBox(height: 6),
        SlideIn(
          key: ValueKey('v-${q.questionId}'),
          child: _Verdict(result: r),
        ),
        const SizedBox(height: 4),
      ],
      QuestionFrame(
        categoryLabel: _chipLabel(q),
        categoryIcon: categoryIcons[cat] ?? Icons.shuffle,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            QuranText(
              q.prompt,
              textAlign: TextAlign.center,
              style: (r == null ? theme.textTheme.titleLarge : theme.textTheme.titleMedium)?.copyWith(
                fontSize: r == null ? (compactRound(context) ? 19 : 21) : 17,
                height: compactRound(context) ? 1.55 : 1.7,
              ),
            ),
            if (where != null) ...[
              const SizedBox(height: 4),
              Text(q.ayah == null ? 'سورة $where' : '$where: ${q.ayah}', style: theme.textTheme.labelSmall),
            ],
          ],
        ),
      ),
      SizedBox(height: compactRound(context) ? 10 : 18),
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
  /// أسفل الشاشة: العدّاد بين خانتي الصحيحة وأفضل نتيجة، ونجوم الجولة؛ وبعد الإجابة زرّا الانتقال والإبلاغ.
  Widget _footer(ShownQuestion q, AnswerResult? r) {
    final answered = _review.length;
    final correct = _review.where((x) => x.isCorrect).length;
    return Material(
      color: BrandColors.cream,
      child: SafeArea(
        top: false,
        child: Readable(
          shrinkHeight: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (r == null) ...[
                  TimerPanel(
                    remaining: _remaining,
                    total: q.timeLimit.toDouble(),
                    waiting: _delay > 0,
                    start: (Icons.check_circle, '$correct/$answered', 'إجابات صحيحة'),
                    end: (Icons.emoji_events, _best == null ? '—' : '$_best', 'أفضل نتيجة'),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          _delay > 0
                              ? 'شاهد اللقطة، ثم يبدأ العدّاد'
                              : (q.type == 'ordering' ? 'رتّب ثم أكّد قبل انتهاء الوقت' : 'اختر إجابتك قبل انتهاء الوقت'),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: BrandColors.deepGreen, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 10),
                      MedalStars(correct: correct, answered: answered),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 6),
                  _actions(q, r),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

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
            onPressed: () => launchUrl(surahAppAyahUrl(q.surah!, q.ayah!), mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.menu_book_outlined, size: 20),
            label: Text('اقرأ الآية في مصحف سورة (${surahName(q.surah)}: ${q.ayah})'),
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
