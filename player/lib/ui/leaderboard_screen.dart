import 'package:material_ui/material_ui.dart';

import '../data/game_api.dart';
import '../data/models.dart';
import 'avatars.dart';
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
              // التصنيفات تلتف على سطرين بدل صف أفقي يخرج بعضه عن الشاشة.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    ChoiceChip(label: const Text('الكل'), selected: _category == null, onSelected: (_) => _change(clearCategory: true)),
                    for (final c in categoryNames.entries)
                      ChoiceChip(
                        label: Text(c.value),
                        selected: _category == c.key,
                        onSelected: (_) => _change(category: c.key),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: _ScoringNote(weekly: _kind == 'weekly'),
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
                      return Column(
                        children: [
                          Expanded(
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.emoji_events_outlined, size: 48, color: BrandColors.muted),
                                  const SizedBox(height: 8),
                                  Text('لا نتائج بعد. كن أول من يلعب!', style: theme.textTheme.bodyLarge),
                                ],
                              ),
                            ),
                          ),
                          _MyPlace(entry: null, api: widget.api),
                        ],
                      );
                    }
                    final me = rows.where((e) => e.isMe).firstOrNull;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            itemCount: rows.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, i) => _Row(entry: rows[i], api: widget.api),
                          ),
                        ),
                        _MyPlace(entry: me, api: widget.api),
                      ],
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
  const _Row({required this.entry, required this.api});
  final LeaderboardEntry entry;
  final GameApi api;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final medal = _medals[e.rank];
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
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: BrandColors.muted),
                    ),
            ),
            const SizedBox(width: 8),
            PlayerAvatar(
              name: e.name,
              avatar: e.avatar,
              photoUrl: e.photoPath == null ? null : api.photoUrl(e.photoPath!),
              size: 38,
              highlight: e.isMe,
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
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: BrandColors.olive),
            ),
            const SizedBox(width: 4),
            Text('نقطة', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// سطر يشرح طريقة حساب النقاط، كما يحسبها الخادم.
class _ScoringNote extends StatelessWidget {
  const _ScoringNote({required this.weekly});
  final bool weekly;

  static const rules =
      'للإجابة الصحيحة 10 أو 20 أو 30 نقطة بحسب صعوبة السؤال، وتزيد حتى النصف كلما أسرعت، '
      'ومن ثالث إجابة صحيحة متتالية 5 نقاط إضافية لكل إجابة. نقاط تحدي اليوم مضاعفة، ولا خصم على الخطأ.';

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
    decoration: BoxDecoration(
      color: BrandColors.paper,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: BrandColors.border),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(Icons.info_outline, size: 18, color: BrandColors.olive),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            weekly ? '$rules تبدأ لوحة الأسبوع من جديد كل جمعة.' : rules,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: BrandColors.deepGreen),
          ),
        ),
      ],
    ),
  );
}

/// بطاقة «مركزك» ثابتة أسفل اللوحة، تظهر حتى لو كان اللاعب خارج القائمة الظاهرة.
class _MyPlace extends StatelessWidget {
  const _MyPlace({required this.entry, required this.api});
  final LeaderboardEntry? entry;
  final GameApi api;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final theme = Theme.of(context);
    return Material(
      color: BrandColors.cream,
      child: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: BrandColors.correctTint,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: BrandColors.olive, width: 1.6),
            boxShadow: const [BoxShadow(color: Color(0x143F4B26), blurRadius: 10, offset: Offset(0, -2))],
          ),
          child: e == null
              ? Row(
                  children: [
                    Icon(Icons.flag_outlined, color: BrandColors.olive),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('مركزك: لم تدخل هذه اللوحة بعد. أجب إجابة صحيحة في جولة لتظهر فيها.', style: theme.textTheme.bodyMedium),
                    ),
                  ],
                )
              : Semantics(
                  label: 'مركزك ${e.rank}، ${e.points} نقطة',
                  excludeSemantics: true,
                  child: Row(
                    children: [
                      Text('مركزك', style: theme.textTheme.titleSmall?.copyWith(color: BrandColors.deepGreen)),
                      const SizedBox(width: 10),
                      Text('${e.rank}', style: theme.textTheme.headlineSmall?.copyWith(color: BrandColors.olive, height: 1.1)),
                      const SizedBox(width: 12),
                      PlayerAvatar(
                        name: e.name,
                        avatar: e.avatar,
                        photoUrl: e.photoPath == null ? null : api.photoUrl(e.photoPath!),
                        size: 34,
                        highlight: true,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          e.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        '${e.points}',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: BrandColors.olive),
                      ),
                      const SizedBox(width: 4),
                      Text('نقطة', style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
