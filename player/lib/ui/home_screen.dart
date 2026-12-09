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
import 'ornaments.dart';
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
  bool _showHowTo = false;
  DailyStatus? _daily;
  Map<int, CategoryStat>? _stats;

  @override
  void initState() {
    super.initState();
    _loadLocal();
    _loadDaily();
    _loadStats();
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

  Future<void> _loadStats() async {
    try {
      final list = await widget.api.categoryStats();
      if (mounted) setState(() => _stats = {for (final c in list) c.id: c});
    } catch (_) {
      // بلا إحصاء تظهر التصنيفات دون أعداد.
    }
  }

  Future<void> _refresh() async {
    final p = await widget.api.currentPlayer();
    if (p != null && mounted) setState(() => _player = p);
    await _loadLocal();
    await _loadDaily();
    await _loadStats();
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
                  streak: _daily?.dayStreak ?? 0,
                  seconds: _player.timeLimit,
                  onPlay: () => _play(null),
                  avatar: PlayerAvatar(
                    name: _player.name,
                    avatar: _player.avatar,
                    photoUrl: _player.photoPath == null ? null : widget.api.photoUrl(_player.photoPath!),
                    size: 52,
                  ),
                  onAvatarTap: () => _open(SettingsScreen(api: widget.api, player: _player)),
                ),
                if (_showHowTo) ...[const SizedBox(height: 10), _HowTo(onClose: _dismissHowTo, seconds: _player.timeLimit)],
                const SizedBox(height: 16),
                Text('اختر تصنيفًا', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  // ارتفاع ثابت يتسع مع تكبير الخط في إعدادات الجهاز.
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 112 + 52 * MediaQuery.textScalerOf(context).scale(1),
                  ),
                  children: [
                    for (final c in categoryNames.entries)
                      _CategoryCard(id: c.key, name: c.value, stat: _stats?[c.key], onTap: () => _play(c.key)),
                  ],
                ),
                if (_daily != null) ...[const SizedBox(height: 16), _DailyCard(status: _daily!, onPlay: _playDaily)],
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
    required this.onPlay,
    required this.avatar,
    required this.onAvatarTap,
    this.streak = 0,
    this.seconds = 20,
  });
  final Widget avatar;
  final VoidCallback onAvatarTap;
  final String name;
  final String level;
  final int? best;
  final int streak;
  final int seconds;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: Colors.white);
    final season = seasonOf(DateTime.now());
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [BrandColors.olive, BrandColors.oliveDark],
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
          ),
        ),
        child: CustomPaint(
          painter: _HeroPattern(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (season != null) ...[
                  Row(
                    children: [
                      Icon(Icons.nightlight_round, color: BrandColors.goldBright, size: 18),
                      const SizedBox(width: 6),
                      Text(season.title, style: white.copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          season.line,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontFamily: quranFrameFont, fontSize: 16, color: BrandColors.goldBright),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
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
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'أهلًا $name',
                            style: white.copyWith(fontSize: 21, fontWeight: FontWeight.w700),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Wrap(
                            spacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text('مستواك: $level', style: white.copyWith(fontSize: 14)),
                              if (streak >= 1)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.local_fire_department, color: BrandColors.goldBright, size: 17),
                                    Text(
                                      streak == 1 ? 'بدأت سلسلتك' : '$streak أيام',
                                      style: white.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                              if (best != null) Text('أفضل نتيجة: $best', style: white.copyWith(fontSize: 13.5)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: BrandColors.goldBright,
                    foregroundColor: BrandColors.oliveDark,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: onPlay,
                  icon: const Icon(Icons.play_arrow_rounded, size: 26),
                  label: const Text('جولة منوّعة', style: TextStyle(fontSize: 18)),
                ),
                const SizedBox(height: 6),
                Text(
                  'عشرة أسئلة منوّعة · $seconds ثانية للسؤال · بلا خصم على الخطأ',
                  style: white.copyWith(fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// نجوم ثمانية باهتة في خلفية البطاقة الرئيسية.
class _HeroPattern extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.07);
    for (final (dx, dy, r) in [(0.08, 0.2, 46.0), (0.02, 0.85, 30.0), (0.25, 0.98, 18.0), (0.93, 1.05, 40.0)]) {
      drawStar(canvas, Offset(size.width * dx, size.height * dy), r, paint);
    }
  }

  @override
  bool shouldRepaint(_HeroPattern old) => false;
}

/// «كيف تلعب؟» سطر واحد يظهر أول مرة فقط.
class _HowTo extends StatelessWidget {
  const _HowTo({required this.onClose, this.seconds = 20});
  final VoidCallback onClose;
  final int seconds;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 4, 6),
    decoration: BoxDecoration(
      color: BrandColors.goldTint,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: BrandColors.gold.withValues(alpha: 0.4)),
    ),
    child: Row(
      children: [
        Icon(Icons.tips_and_updates_outlined, color: BrandColors.gold),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'كيف تلعب؟ أجب خلال $seconds ثانية، وكلما أسرعت وتتابعت إجاباتك زادت نقاطك، وبعد كل سؤال فائدة ومصدرها.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: BrandColors.deepGreen),
          ),
        ),
        IconButton(tooltip: 'إخفاء', onPressed: onClose, icon: const Icon(Icons.close, size: 20)),
      ],
    ),
  );
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.id, required this.name, required this.stat, required this.onTap});
  final int id;
  final String name;
  final CategoryStat? stat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final st = stat;
    final soon = st != null && st.available == 0;
    final accent = categoryAccent(id);
    final theme = Theme.of(context);
    return Semantics(
      button: !soon,
      enabled: !soon,
      label: soon ? '$name، قريبًا' : (st == null ? name : '$name، ${st.available} سؤال، أتقنت ${st.mastered}'),
      excludeSemantics: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: soon ? null : onTap,
          child: Stack(
            children: [
              PositionedDirectional(
                top: -18,
                end: -18,
                child: CustomPaint(
                  size: const Size(70, 70),
                  painter: _CornerStar(accent.withValues(alpha: soon ? 0.05 : 0.1)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CategoryMedallion(categoryId: id, size: 54, muted: soon),
                    const SizedBox(height: 8),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: soon ? BrandColors.muted : null),
                    ),
                    const SizedBox(height: 4),
                    if (soon)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(color: BrandColors.goldTint, borderRadius: BorderRadius.circular(10)),
                        child: Text(
                          'قريبًا',
                          style: theme.textTheme.labelSmall?.copyWith(color: BrandColors.gold, fontWeight: FontWeight.w700),
                        ),
                      )
                    else if (st != null) ...[
                      Text('أتقنت ${st.mastered} من ${st.available}', style: theme.textTheme.labelSmall),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: st.available == 0 ? 0 : (st.mastered / st.available).clamp(0, 1),
                          minHeight: 5,
                          color: accent,
                          backgroundColor: BrandColors.border,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CornerStar extends CustomPainter {
  _CornerStar(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => drawStar(canvas, size.center(Offset.zero), size.width / 2, Paint()..color = color);

  @override
  bool shouldRepaint(_CornerStar old) => old.color != color;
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
