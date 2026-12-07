import 'package:material_ui/material_ui.dart';

import '../data/game_api.dart';
import '../data/local_store.dart';
import '../data/models.dart';
import 'brand.dart';
import 'leaderboard_screen.dart';
import 'round_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.api, required this.player});
  final GameApi api;
  final Player player;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Player _player = widget.player;
  int? _best;
  int? _last;
  bool _showHowTo = false;

  @override
  void initState() {
    super.initState();
    _loadLocal();
    LocalStore.changes.addListener(_loadLocal);
  }

  @override
  void dispose() {
    LocalStore.changes.removeListener(_loadLocal);
    super.dispose();
  }

  Future<void> _loadLocal() async {
    try {
      final store = await LocalStore.open();
      if (!mounted) return;
      setState(() {
        _best = store.bestOverall;
        _last = store.lastScore;
        _showHowTo = !store.seenHowTo;
      });
    } catch (_) {
      // التخزين المحلي غير متاح: نعرض الرئيسية بدونه.
    }
  }

  Future<void> _dismissHowTo() async {
    setState(() => _showHowTo = false);
    try {
      await (await LocalStore.open()).markHowToSeen();
    } catch (_) {}
  }

  Future<void> _play(int? category) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoundScreen(api: widget.api, categoryId: category),
      ),
    );
    // قد يكون اللاعب ترقّى في الجولة، وتغيّرت أفضل نتيجة.
    final p = await widget.api.currentPlayer();
    if (p != null && mounted) setState(() => _player = p);
    await _loadLocal();
  }

  void _openLeaderboard() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => LeaderboardScreen(api: widget.api)));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 560 ? 3 : 2;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandMark(size: 28),
            SizedBox(width: 10),
            Flexible(child: Text('اختبر معلوماتك القرآنية', overflow: TextOverflow.ellipsis)),
          ],
        ),
        actions: [
          TextButton.icon(onPressed: _openLeaderboard, icon: const Icon(Icons.leaderboard), label: const Text('المتصدرون')),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Readable(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _Hero(
                name: _player.name,
                level: levelNames[_player.level] ?? _player.level,
                best: _best,
                last: _last,
                onPlay: () => _play(null),
              ),
              if (_showHowTo) ...[const SizedBox(height: 12), _HowTo(onClose: _dismissHowTo)],
              const SizedBox(height: 20),
              Text('أو اختر تصنيفًا', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                // ارتفاع ثابت يتسع مع تكبير الخط في إعدادات الجهاز.
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 96 + 48 * MediaQuery.textScalerOf(context).scale(1),
                ),
                children: [
                  for (final c in categoryNames.entries)
                    _CategoryCard(name: c.value, icon: categoryIcons[c.key] ?? Icons.quiz, onTap: () => _play(c.key)),
                ],
              ),
              const SizedBox(height: 16),
              _WeeklyBanner(onTap: _openLeaderboard),
              const SizedBox(height: 20),
              Center(
                child: Text(
                  'مراجعة علمية: الفريق العلمي لمركز تفسير للدراسات القرآنية',
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.name, required this.level, required this.best, required this.last, required this.onPlay});
  final String name;
  final String level;
  final int? best;
  final int? last;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: Colors.white);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [BrandColors.olive, BrandColors.oliveDark],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('أهلًا $name', style: white.copyWith(fontSize: 22, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('مستواك: $level', style: white.copyWith(fontSize: 15)),
                  ],
                ),
              ),
              const BrandMark(size: 52, color: BrandColors.goldBright),
            ],
          ),
          if (best != null) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                _Stat(label: 'أفضل نتيجة', value: '$best'),
                const SizedBox(width: 10),
                if (last != null) _Stat(label: 'آخر جولة', value: '$last'),
              ],
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: BrandColors.goldBright,
              foregroundColor: BrandColors.oliveDark,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            onPressed: onPlay,
            icon: const Icon(Icons.play_arrow_rounded, size: 28),
            label: const Text('جولة منوّعة', style: TextStyle(fontSize: 19)),
          ),
          const SizedBox(height: 8),
          Text('عشرة أسئلة، لكل سؤال عشرون ثانية، ولا خصم على الخطأ.', style: white.copyWith(fontSize: 14), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 13)),
          Text(
            value,
            style: const TextStyle(color: BrandColors.goldBright, fontSize: 22, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}

class _HowTo extends StatelessWidget {
  const _HowTo({required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget step(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: BrandColors.correctTint,
            child: Icon(icon, color: BrandColors.olive, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('كيف تلعب؟', style: theme.textTheme.titleMedium)),
                IconButton(tooltip: 'إخفاء', onPressed: onClose, icon: const Icon(Icons.close)),
              ],
            ),
            step(Icons.touch_app, 'اختر الإجابة قبل نهاية العشرين ثانية.'),
            step(Icons.bolt, 'كلما أسرعت زادت نقاطك، والإجابات المتتابعة تزيدها أكثر.'),
            step(Icons.lightbulb_outline, 'بعد كل سؤال فائدة ومصدرها، ولا خصم على الخطأ.'),
          ],
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.name, required this.icon, required this.onTap});
  final String name;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: BrandColors.correctTint,
              child: Icon(icon, color: BrandColors.olive, size: 26),
            ),
            const SizedBox(height: 10),
            Text(
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ),
  );
}

/// تذكير بموعد تجدد لوحة الأسبوع (كل جمعة).
class _WeeklyBanner extends StatelessWidget {
  const _WeeklyBanner({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final days = daysUntilFriday(DateTime.now());
    final when = switch (days) {
      0 => 'اليوم',
      1 => 'غدًا',
      2 => 'بعد يومين',
      _ => 'بعد $days أيام',
    };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(Icons.emoji_events, color: BrandColors.gold, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Text('تتجدد لوحة الأسبوع $when، الجمعة. نافس على صدارتها الآن.', style: Theme.of(context).textTheme.bodyMedium),
              ),
              const Icon(Icons.chevron_right, color: BrandColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// عدد الأيام حتى الجمعة القادمة (صفر إن كان اليوم جمعة).
int daysUntilFriday(DateTime now) => (DateTime.friday - now.weekday) % 7;
