import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'round_chrome.dart';

/// حالة خيار الإجابة.
enum ChoiceState { idle, selected, correct, wrong, dimmed }

/// أزرار الإجابة حسب نوع السؤال. [onAnswer] يُستدعى مرة واحدة بالإجابة بصيغة الخادم.
///
/// بعد الإجابة تبقى الخيارات ظاهرة: [correctAnswer] يُلوَّن أخضر، واختيار اللاعب الخاطئ أحمر.
class AnswerInput extends StatefulWidget {
  const AnswerInput({
    super.key,
    required this.type,
    required this.options,
    required this.enabled,
    required this.onAnswer,
    this.chosen,
    this.correctAnswer,
    this.revealed = false,
  });
  final String type;
  final List<String>? options;
  final bool enabled;
  final ValueChanged<Object> onAnswer;

  /// ما اختاره اللاعب (رقم الخيار أو true/false)، ويبقى ظاهرًا أثناء الإرسال وبعده.
  final Object? chosen;

  /// الإجابة الصحيحة بصيغة الخادم، بعد الكشف.
  final Object? correctAnswer;
  final bool revealed;

  @override
  State<AnswerInput> createState() => _AnswerInputState();
}

class _AnswerInputState extends State<AnswerInput> {
  late final List<String> _order = [...?widget.options];

  OrnateState _ornate(Object value) => switch (_stateOf(value)) {
    ChoiceState.correct => OrnateState.correct,
    ChoiceState.wrong => OrnateState.wrong,
    ChoiceState.selected => OrnateState.selected,
    ChoiceState.dimmed => OrnateState.dimmed,
    ChoiceState.idle => OrnateState.idle,
  };

  ChoiceState _stateOf(Object value) {
    if (widget.revealed) {
      if (value == widget.correctAnswer) return ChoiceState.correct;
      if (value == widget.chosen) return ChoiceState.wrong;
      return ChoiceState.dimmed;
    }
    if (widget.chosen != null) return value == widget.chosen ? ChoiceState.selected : ChoiceState.dimmed;
    return ChoiceState.idle;
  }

  @override
  Widget build(BuildContext context) {
    final canAnswer = widget.enabled && widget.chosen == null && !widget.revealed;
    void answer(Object v) {
      if (canAnswer) widget.onAnswer(v);
    }

    switch (widget.type) {
      case 'true_false':
        return Row(
          children: [
            Expanded(
              child: OrnateOption(
                label: 'صواب',
                tall: true,
                icon: Icons.check_circle_outline,
                state: _ornate(true),
                onTap: canAnswer ? () => answer(true) : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OrnateOption(
                label: 'خطأ',
                tall: true,
                icon: Icons.highlight_off,
                state: _ornate(false),
                onTap: canAnswer ? () => answer(false) : null,
              ),
            ),
          ],
        );
      case 'ordering':
        final enabled = canAnswer;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!widget.revealed) ...[
              Text('اسحب العناصر لترتيبها من الأول إلى الأخير', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
            ],
            ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: enabled,
              onReorderItem: (from, to) => setState(() => _order.insert(to, _order.removeAt(from))),
              children: [
                for (var i = 0; i < _order.length; i++)
                  Padding(
                    key: ValueKey(_order[i]),
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        minTileHeight: minTouch + 4,
                        leading: CircleAvatar(
                          backgroundColor: BrandColors.correctTint,
                          foregroundColor: BrandColors.deepGreen,
                          child: Text('${i + 1}'),
                        ),
                        title: Text(_order[i], style: const TextStyle(fontSize: 16)),
                      ),
                    ),
                  ),
              ],
            ),
            if (!widget.revealed) ...[
              const SizedBox(height: 8),
              FilledButton(onPressed: enabled ? () => widget.onAnswer(List<String>.of(_order)) : null, child: const Text('تأكيد الترتيب')),
            ],
          ],
        );
      default: // mcq و visual
        final o = widget.options ?? const [];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // بعد الكشف تبقى الإجابة الصحيحة واختيار اللاعب فقط، لتظهر الفائدة دون تمرير.
            for (var i = 0; i < o.length; i++)
              if (!widget.revealed || _stateOf(i) != ChoiceState.dimmed) ...[
                OrnateOption(
                  label: o[i],
                  letter: _letters[i % _letters.length],
                  state: _ornate(i),
                  onTap: canAnswer ? () => answer(i) : null,
                ),
                SizedBox(height: compactRound(context) ? 8 : 12),
              ],
          ],
        );
    }
  }
}

const _letters = ['أ', 'ب', 'ج', 'د', 'هـ', 'و'];

/// خيار إجابة بحالات واضحة: عادي، مختار، صحيح، خاطئ، باهت.
class ChoiceTile extends StatefulWidget {
  const ChoiceTile({
    super.key,
    required this.label,
    required this.state,
    required this.onTap,
    this.letter,
    this.centered = false,
    this.tall = false,
    this.leadingIcon,
  });
  final String label;

  /// زرّا صواب/خطأ أطول وبأيقونة، ليملآ الشاشة بوضوح.
  final bool tall;
  final IconData? leadingIcon;
  final String? letter;

  /// للخيارين القصيرين (صواب/خطأ): النص في الوسط.
  final bool centered;
  final ChoiceState state;
  final VoidCallback? onTap;

  @override
  State<ChoiceTile> createState() => _ChoiceTileState();
}

class _ChoiceTileState extends State<ChoiceTile> {
  bool _hover = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final active = widget.onTap != null;
    final (Color fill, Color border, Color fg) = switch (s) {
      ChoiceState.correct => (BrandColors.correct, BrandColors.correct, Colors.white),
      ChoiceState.wrong => (BrandColors.wrong, BrandColors.wrong, Colors.white),
      ChoiceState.selected => (BrandColors.correctTint, BrandColors.olive, BrandColors.deepGreen),
      ChoiceState.dimmed => (BrandColors.card.withValues(alpha: 0.6), BrandColors.border, BrandColors.muted),
      ChoiceState.idle => (
        _hover ? BrandColors.correctTint : BrandColors.card,
        _hover ? BrandColors.olive : BrandColors.border,
        BrandColors.deepGreen,
      ),
    };
    final icon = switch (s) {
      ChoiceState.correct => Icons.check_circle,
      ChoiceState.wrong => Icons.cancel,
      _ => null,
    };
    final semantic = switch (s) {
      ChoiceState.correct => '${widget.label}، الإجابة الصحيحة',
      ChoiceState.wrong => '${widget.label}، اختيارك غير صحيح',
      ChoiceState.selected => '${widget.label}، اخترته',
      _ => widget.label,
    };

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
            scale: _pressed ? 0.98 : 1,
            duration: const Duration(milliseconds: 90),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              constraints: BoxConstraints(minHeight: widget.tall ? 96 : minTouch + 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border, width: s == ChoiceState.idle && !_hover ? 1.2 : 1.8),
                boxShadow: s == ChoiceState.idle ? const [BoxShadow(color: Color(0x0F3F4B26), blurRadius: 6, offset: Offset(0, 2))] : null,
              ),
              child: widget.tall
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon ?? widget.leadingIcon, color: fg == Colors.white ? Colors.white : BrandColors.olive, size: 30),
                        const SizedBox(height: 6),
                        Text(
                          widget.label,
                          style: TextStyle(fontSize: 19, height: 1.3, color: fg, fontWeight: FontWeight.w700),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        if (widget.letter != null) ...[
                          Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: fg == Colors.white ? Colors.white.withValues(alpha: 0.22) : BrandColors.cream,
                            ),
                            child: Text(
                              widget.letter!,
                              style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Text(
                            widget.label,
                            textAlign: widget.centered ? TextAlign.center : TextAlign.start,
                            style: TextStyle(
                              fontSize: widget.centered ? 19 : 17,
                              height: 1.5,
                              color: fg,
                              fontWeight: widget.centered ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (icon != null) ...[const SizedBox(width: 8), Icon(icon, color: Colors.white)],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
