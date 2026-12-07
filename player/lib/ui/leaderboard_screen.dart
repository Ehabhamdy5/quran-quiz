import 'package:material_ui/material_ui.dart';

import '../data/game_api.dart';
import '../data/models.dart';
import 'brand.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key, required this.api});
  final GameApi api;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  String _kind = 'weekly';
  int? _category;
  late Future<List<LeaderboardEntry>> _entries = _load();

  Future<List<LeaderboardEntry>> _load() => widget.api.leaderboard(kind: _kind, categoryId: _category);

  void _change({String? kind, int? category, bool clearCategory = false}) => setState(() {
    _kind = kind ?? _kind;
    _category = clearCategory ? null : (category ?? _category);
    _entries = _load();
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('لوحة المتصدرين')),
      body: SafeArea(
        child: Readable(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'weekly', label: Text('هذا الأسبوع')),
                    ButtonSegment(value: 'all_time', label: Text('كل الأوقات')),
                  ],
                  selected: {_kind},
                  onSelectionChanged: (s) => _change(kind: s.first),
                ),
              ),
              SizedBox(
                height: minTouch,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    ChoiceChip(label: const Text('الكل'), selected: _category == null, onSelected: (_) => _change(clearCategory: true)),
                    for (final c in categoryNames.entries) ...[
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(c.value),
                        selected: _category == c.key,
                        onSelected: (_) => _change(category: c.key),
                      ),
                    ],
                  ],
                ),
              ),
              if (_kind == 'weekly')
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text('تبدأ لوحة الأسبوع من جديد كل جمعة', style: theme.textTheme.bodySmall),
                ),
              const SizedBox(height: 8),
              Expanded(
                child: FutureBuilder<List<LeaderboardEntry>>(
                  future: _entries,
                  builder: (context, snap) {
                    if (snap.hasError) return Center(child: Text('${snap.error}'));
                    if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                    final rows = snap.data!;
                    if (rows.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.emoji_events_outlined, size: 48, color: BrandColors.muted),
                            const SizedBox(height: 8),
                            Text('لا نتائج بعد. كن أول من يلعب!', style: theme.textTheme.bodyLarge),
                          ],
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: rows.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => _Row(entry: rows[i]),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _medals = {1: Color(0xFFD4A94A), 2: Color(0xFFA7A9A0), 3: Color(0xFFB5794A)};

class _Row extends StatelessWidget {
  const _Row({required this.entry});
  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final medal = _medals[e.rank];
    final initial = e.name.trim().isEmpty ? '؟' : e.name.trim().characters.first;
    return Semantics(
      label: 'المركز ${e.rank}، ${e.name}${e.isMe ? '، أنت' : ''}، ${e.points} نقطة',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: e.isMe ? BrandColors.correctTint : BrandColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: e.isMe ? BrandColors.olive : BrandColors.border, width: e.isMe ? 1.6 : 1),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: medal != null
                  ? Icon(Icons.emoji_events, color: medal, size: 26)
                  : Text(
                      '${e.rank}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: BrandColors.muted),
                    ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 18,
              backgroundColor: e.isMe ? BrandColors.olive : BrandColors.cream,
              foregroundColor: e.isMe ? Colors.white : BrandColors.deepGreen,
              child: Text(initial, style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                e.isMe ? '${e.name} (أنت)' : e.name,
                style: TextStyle(fontSize: 16, fontWeight: e.isMe ? FontWeight.w700 : FontWeight.w500),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '${e.points}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: BrandColors.olive),
            ),
            const SizedBox(width: 4),
            const Text('نقطة', style: TextStyle(fontSize: 13, color: BrandColors.muted)),
          ],
        ),
      ),
    );
  }
}
