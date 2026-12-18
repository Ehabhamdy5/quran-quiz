import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'round_chrome.dart';

/// أزرار الإجابة حسب نوع السؤال. [onAnswer] يُستدعى مرة واحدة بالإجابة بصيغة الخادم.
///
/// بعد الإجابة تبقى الخيارات كلها ظاهرة: [correctAnswer] أخضر بأيقونة ونص، واختيار اللاعب الخاطئ أحمر بأيقونة ونص.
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

  OptionState _stateOf(Object value) {
    if (widget.revealed) {
      if (value == widget.correctAnswer) return OptionState.correct;
      if (value == widget.chosen) return OptionState.wrong;
      return OptionState.other;
    }
    if (widget.chosen != null) return value == widget.chosen ? OptionState.selected : OptionState.other;
    return OptionState.idle;
  }

  /// حجم خط موحّد للخيارات كلها، يصغر قليلًا إن طالت إحدى الإجابات.
  static double fontFor(List<String> options) {
    final longest = options.fold<int>(0, (m, o) => o.length > m ? o.length : m);
    if (longest > 48) return 15.5;
    if (longest > 28) return 16.5;
    return 17.5;
  }

  @override
  Widget build(BuildContext context) {
    final canAnswer = widget.enabled && widget.chosen == null && !widget.revealed;
    void answer(Object v) {
      if (canAnswer) widget.onAnswer(v);
    }

    final gap = compactRound(context) ? 10.0 : 12.0;
    switch (widget.type) {
      case 'true_false':
        return Row(
          children: [
            Expanded(
              child: AnswerOption(
                label: 'صواب',
                tall: true,
                icon: Icons.check_circle_outline,
                state: _stateOf(true),
                onTap: canAnswer ? () => answer(true) : null,
              ),
            ),
            SizedBox(width: gap),
            Expanded(
              child: AnswerOption(
                label: 'خطأ',
                tall: true,
                icon: Icons.highlight_off,
                state: _stateOf(false),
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
        final size = fontFor(o);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // بعد الكشف تبقى الخيارات كلها ظاهرة ليقارن اللاعب بينها ويتعلم.
            for (var i = 0; i < o.length; i++) ...[
              AnswerOption(
                label: o[i],
                letter: _letters[i % _letters.length],
                state: _stateOf(i),
                fontSize: size,
                onTap: canAnswer ? () => answer(i) : null,
              ),
              if (i < o.length - 1) SizedBox(height: gap),
            ],
          ],
        );
    }
  }
}

const _letters = ['أ', 'ب', 'ج', 'د', 'هـ', 'و'];
