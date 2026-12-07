import 'package:material_ui/material_ui.dart';

import '../data/game_api.dart';
import '../data/local_store.dart';
import '../data/models.dart';
import 'avatars.dart';
import 'brand.dart';
import 'challenge_screen.dart';
import 'extras.dart';
import 'leaderboard_screen.dart';
import 'notebook_screen.dart';
import 'profile_screen.dart';
import 'round_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.api, required this.player, this.challengeId});
  final GameApi api;
  final Player player;

  /// رابط تحدٍّ فُتح به التطبيق، يُعرض فوق الرئيسية.
  final String? challengeId;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Player _player = widget.player;
  int? _best;
  int? _last;
  bool _showHowTo = false;
  DailyStatus? _daily;

  @override
  void initState() {
    super.initState();
    _loadLocal();
    _loadDaily();
    LocalStore.changes.addListener(_loadLocal);
    LocalStore.changes.addListener(_loadDaily);
    final challenge = widget.challengeId;
    if (challenge != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context)
            .push(
              MaterialPageRoute(
                builder: (_) => ChallengeScreen(api: widget.api, sourceRoundId: challenge),
              ),
            )
            .then((_) => _refresh());
      });
    }
  }

  Future<void> _loadDaily() async {
    try {
      final d = await widget.api.dailyStatus();
      if (mounted) setState(() => _daily = d);
    } catch (_) {
      // تحدي اليوم يُخفى إن تعذّر جلب حالته.
    }
  }

  Future<void> _refresh() async {
    final p = await widget.api.currentPlayer();
    if (p != null && mounted) setState(() => _player = p);
    await _loadLocal();
    await _loadDaily();
  }

  Future<void> _playDaily() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoundScreen(api: widget.api, categoryId: null, kind: 'daily'),
      ),
    );
    await _refresh();
  }

  void _open(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen)).then((_) => _refresh());

  @override
  void dispose() {
    LocalStore.changes.removeListener(_loadLocal);
    LocalStore.changes.removeListener(_loadDaily);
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
    await _refresh();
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
          IconButton(
            tooltip: 'إعداداتي',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _open(SettingsScreen(api: widget.api, player: _player)),
          ),
          if (width < 420)
            IconButton(tooltip: 'المتصدرون', onPressed: _openLeaderboard, icon: const Icon(Icons.leaderboard))
          else
            TextButton.icon(onPressed: _openLeaderboard, icon: const Icon(Icons.leaderboard), label: const Text('المتصدرون')),
          const SizedBox(width: 8),
        ],
      ),
      body: PatternBackground(
        child: SafeArea(
          child: Readable(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _Hero(
                  name: _player.name,
                  level: levelNames[_player.level] ?? _player.level,
                  best: _best,
                  last: _last,
                  streak: _daily?.dayStreak ?? 0,
                  onPlay: () => _play(null),
                  avatar: PlayerAvatar(
                    name: _player.name,
                    avatar: _player.avatar,
                    photoUrl: _player.photoPath == null ? null : widget.api.photoUrl(_player.photoPath!),
                    size: 56,
                  ),
                  onAvatarTap: () => _open(SettingsScreen(api: widget.api, player: _player)),
                ),
                if (_daily != null) ...[const SizedBox(height: 12), _DailyCard(status: _daily!, onPlay: _playDaily)],
                if (_showHowTo) ...[const SizedBox(height: 12), _HowTo(onClose: _dismissHowTo)],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _QuickLink(
                        icon: Icons.person_outline,
                        label: 'ملفي وإنجازاتي',
                        onTap: () => _open(ProfileScreen(api: widget.api)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QuickLink(
                        icon: Icons.menu_book_outlined,
                        label: 'دفتر الفوائد',
                        onTap: () => _open(NotebookScreen(api: widget.api)),
                      ),
                    ),
                  ],
                ),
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
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.name,
    required this.level,
    required this.best,
    required this.last,
    required this.onPlay,
    required this.avatar,
    required this.onAvatarTap,
    this.streak = 0,
  });
  final Widget avatar;
  final VoidCallback onAvatarTap;
  final String name;
  final String level;
  final int? best;
  final int? last;
  final int streak;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: Colors.white);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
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
                    if (streak >= 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.local_fire_department, color: BrandColors.goldBright, size: 20),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                streak == 1 ? 'بدأت سلسلة أيامك' : '$streak أيام متتالية',
                                style: white.copyWith(fontSize: 14, fontWeight: FontWeight.w700),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: 'تغيير صورتي',
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onAvatarTap,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: BrandColors.goldBright, width: 2),
                    ),
                    child: avatar,
                  ),
                ),
              ),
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
            style: TextStyle(color: BrandColors.goldBright, fontSize: 22, fontWeight: FontWeight.w700),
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
              Icon(Icons.emoji_events, color: BrandColors.gold, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Text('تتجدد لوحة الأسبوع $when، الجمعة. نافس على صدارتها الآن.', style: Theme.of(context).textTheme.bodyMedium),
              ),
              Icon(Icons.chevron_right, color: BrandColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// عدد الأيام حتى الجمعة القادمة (صفر إن كان اليوم جمعة).
int daysUntilFriday(DateTime now) => (DateTime.friday - now.weekday) % 7;

class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.status, required this.onPlay});
  final DailyStatus status;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final d = status;
    final hours = d.secondsToReset ~/ 3600;
    final minutes = (d.secondsToReset % 3600) ~/ 60;
    final reset = hours > 0 ? 'بعد $hours ساعة و$minutes دقيقة' : 'بعد $minutes دقيقة';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: BrandColors.goldTint, borderRadius: BorderRadius.circular(14)),
              child: Icon(Icons.wb_sunny, color: BrandColors.gold, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('تحدي اليوم', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  Text(
                    d.played ? 'أنهيته بـ ${d.score ?? 0} نقطة. التحدي التالي $reset.' : 'خمسة أسئلة موحدة لكل اللاعبين، بنقاط مضاعفة.',
                    style: TextStyle(fontSize: 14, color: BrandColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (d.played)
              const Icon(Icons.check_circle, color: BrandColors.correct, size: 30)
            else
              FilledButton(
                onPressed: d.inProgress ? null : onPlay,
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 18)),
                child: Text(d.inProgress ? 'بدأته' : 'العب'),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickLink extends StatelessWidget {
  const _QuickLink({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: minTouch + 8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, color: BrandColors.olive),
              const SizedBox(width: 8),
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
