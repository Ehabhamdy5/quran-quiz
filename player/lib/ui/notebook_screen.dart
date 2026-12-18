import 'package:material_ui/material_ui.dart';

import '../data/game_api.dart';
import '../data/models.dart';
import 'benefit_share.dart';
import 'brand.dart';
import 'extras.dart';

/// دفتر الفوائد: كل سؤال أخطأ فيه اللاعب، بإجابته الصحيحة وفائدته ومصدره.
class NotebookScreen extends StatefulWidget {
  const NotebookScreen({super.key, required this.api});
  final GameApi api;

  @override
  State<NotebookScreen> createState() => _NotebookScreenState();
}

class _NotebookScreenState extends State<NotebookScreen> {
  late final Future<List<NotebookEntry>> _entries = widget.api.myNotebook();
  int? _category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('دفتر الفوائد')),
      body: SafeArea(
        child: FutureBuilder<List<NotebookEntry>>(
          future: _entries,
          builder: (context, snap) {
            if (snap.hasError) return Center(child: Text('${snap.error}'));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final all = snap.data!;
            if (all.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.menu_book_outlined, size: 52, color: BrandColors.muted),
                      const SizedBox(height: 10),
                      Text('دفترك فارغ', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        'كل سؤال لا تُصيبه تُحفظ إجابته وفائدته هنا لتراجعها.',
                        style: theme.textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }
            final shown = _category == null ? all : all.where((e) => e.categoryId == _category).toList();
            final categories = {for (final e in all) e.categoryId}.whereType<int>().toList()..sort();
            return Readable(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Text(
                    '${all.length} فائدة: ما فاتك من أسئلة، وما أضفته بنفسك. راجعها، ثم أعد المحاولة في جولة جديدة.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (categories.length > 1) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      height: minTouch,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          ChoiceChip(
                            label: const Text('الكل'),
                            selected: _category == null,
                            onSelected: (_) => setState(() => _category = null),
                          ),
                          for (final c in categories) ...[
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: Text(categoryNames[c] ?? '$c'),
                              selected: _category == c,
                              onSelected: (_) => setState(() => _category = c),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  for (final e in shown) ...[_Entry(entry: e), const SizedBox(height: 10)],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.entry});
  final NotebookEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (entry.categoryId != null)
              Text(categoryNames[entry.categoryId] ?? '', style: theme.textTheme.labelMedium?.copyWith(color: BrandColors.gold)),
            QuranText(entry.prompt, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.check_circle, color: BrandColors.correct, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(entry.correctText, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline, color: BrandColors.gold, size: 20),
                const SizedBox(width: 6),
                Expanded(child: QuranText(entry.benefit, style: theme.textTheme.bodyLarge)),
              ],
            ),
            const SizedBox(height: 6),
            Text('المصدر: ${entry.sourceText}', style: theme.textTheme.bodySmall),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: BenefitShareButtons(benefit: entry.benefit, source: entry.sourceText),
            ),
          ],
        ),
      ),
    );
  }
}
