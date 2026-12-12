import 'package:material_ui/material_ui.dart';

import '../data/game_api.dart';
import '../data/models.dart';
import 'account_sheet.dart';
import 'avatars.dart';
import 'brand.dart';
import 'extras.dart';
import 'ornaments.dart';

/// ملفي: المستوى والتقدّم نحو التالي، وأرقام شخصية، وسلسلة الأيام، والشارات.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.api});
  final GameApi api;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final Future<PlayerProfile> _profile = widget.api.myProfile();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ملفي وإنجازاتي')),
    body: SafeArea(
      child: FutureBuilder<PlayerProfile>(
        future: _profile,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('${snap.error}'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return Readable(
            child: _Body(p: snap.data!, api: widget.api),
          );
        },
      ),
    ),
  );
}

class _Body extends StatelessWidget {
  const _Body({required this.p, required this.api});
  final PlayerProfile p;
  final GameApi api;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final earned = {for (final b in p.badges) b.id};
    final nextLevel = switch (p.level) {
      'beginner' => 'متوسط',
      'intermediate' => 'متقدم',
      _ => null,
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        AccountCard(api: api),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PlayerAvatar(
                      name: p.name,
                      avatar: p.avatar,
                      photoUrl: p.photoPath == null ? null : api.photoUrl(p.photoPath!),
                      size: 56,
                      highlight: true,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, style: theme.textTheme.headlineSmall),
                          Text('المستوى: ${levelNames[p.level] ?? p.level}', style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (nextLevel != null && p.promoteProgress != null) ...[
                  Text('الطريق إلى مستوى «$nextLevel»', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (var i = 0; i < p.promoteNeeded; i++) ...[
                        Expanded(
                          child: Container(
                            height: 10,
                            decoration: BoxDecoration(
                              color: i < p.promoteProgress! ? BrandColors.olive : BrandColors.border,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                        if (i < p.promoteNeeded - 1) const SizedBox(width: 6),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(_promoteHint(p.promoteNeeded - p.promoteProgress!, nextLevel), style: theme.textTheme.bodySmall),
                ] else
                  Text('بلغت أعلى مستوى، بارك الله فيك.', style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 40 + 56 * MediaQuery.textScalerOf(context).scale(1),
          ),
          children: [
            _Stat(icon: Icons.local_fire_department, label: 'سلسلة الأيام', value: '${p.dayStreak}', note: 'أطولها ${p.bestDayStreak}'),
            _Stat(icon: Icons.sports_esports, label: 'جولات', value: '${p.rounds}'),
            _Stat(
              icon: Icons.track_changes,
              label: 'الدقة',
              value: '${(p.accuracy * 100).round()}%',
              note: '${p.correct} من ${p.answered}',
            ),
            _Stat(icon: Icons.bolt, label: 'زمن الإجابة', value: p.avgSeconds == null ? '—' : '${p.avgSeconds!.toStringAsFixed(1)} ث'),
          ],
        ),
        const SizedBox(height: 20),
        Text('الشارات (${earned.length} من ${badgeInfo.length})', style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        // المكتسبة أولًا، ثم الأقرب إلى الإنجاز.
        LayoutBuilder(
          builder: (context, box) {
            final columns = box.maxWidth >= 520 ? 4 : 3;
            final ids = badgeInfo.keys.toList()
              ..sort((a, b) {
                final ea = earned.contains(a), eb = earned.contains(b);
                if (ea != eb) return ea ? -1 : 1;
                return (_progress(b, p)?.ratio ?? 0).compareTo(_progress(a, p)?.ratio ?? 0);
              });
            return GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 134 + 60 * MediaQuery.textScalerOf(context).scale(1),
              ),
              children: [for (final id in ids) _BadgeTile(id: id, earned: earned.contains(id), progress: _progress(id, p))],
            );
          },
        ),
        const SizedBox(height: 16),
        DeleteMyDataButton(api: api),
      ],
    );
  }
}

/// ما بقي للترقية بعبارة عربية سليمة.
String _promoteHint(int left, String next) {
  final rounds = switch (left) {
    1 => 'جولة واحدة',
    2 => 'جولتان',
    _ when left <= 10 => '$left جولات',
    _ => '$left جولة',
  };
  return 'بقي لك $rounds متتالية بدقة 80% فأكثر للترقية إلى «$next».';
}

/// تقدّم شارة لم تُنل بعد، إن كان لها عدّاد.
({int done, int goal, String unit, double ratio})? _progress(String id, PlayerProfile p) {
  (int, int, String)? raw = switch (id) {
    'first_round' => (p.rounds, 1, 'جولة'),
    'rounds_10' => (p.rounds, 10, 'جولات'),
    'rounds_50' => (p.rounds, 50, 'جولة'),
    'streak_3' => (p.bestDayStreak, 3, 'أيام'),
    'streak_7' => (p.bestDayStreak, 7, 'أيام'),
    'streak_30' => (p.bestDayStreak, 30, 'يومًا'),
    _ when id.startsWith('master_') => (p.correctByCategory[int.tryParse(id.substring(7))] ?? 0, p.masterNeeded, 'إجابة'),
    _ => null,
  };
  if (raw == null) return null;
  final (done, goal, unit) = raw;
  final d = done.clamp(0, goal);
  return (done: d, goal: goal, unit: unit, ratio: goal == 0 ? 0 : d / goal);
}

MedalTier _tierOf(String id) {
  if (id == 'streak_30' || id == 'rounds_50' || id == 'perfect_round') return MedalTier.gold;
  if (id.startsWith('master_') || id == 'streak_7' || id == 'rounds_10') return MedalTier.silver;
  return MedalTier.bronze;
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value, this.note});
  final IconData icon;
  final String label;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: BrandColors.gold, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 13, color: BrandColors.muted),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                if (note != null) Text(note!, style: TextStyle(fontSize: 12, color: BrandColors.muted)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// شارة مرسومة كميدالية؛ المقفلة رمادية وتحتها تقدّمها.
class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.id, required this.earned, required this.progress});
  final String id;
  final bool earned;
  final ({int done, int goal, String unit, double ratio})? progress;

  @override
  Widget build(BuildContext context) {
    final (name, description) = badgeInfo[id] ?? (id, '');
    final pr = progress;
    final theme = Theme.of(context);
    return Semantics(
      label: '$name، $description، ${earned ? 'حصلت عليها' : (pr == null ? 'لم تحصل عليها بعد' : '${pr.done} من ${pr.goal} ${pr.unit}')}',
      excludeSemantics: true,
      child: Tooltip(
        message: description,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
            child: Column(
              children: [
                Medal(tier: _tierOf(id), size: 54, icon: badgeIcon(id), locked: !earned),
                const SizedBox(height: 6),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, height: 1.3, fontWeight: FontWeight.w700, color: earned ? null : BrandColors.muted),
                ),
                const Spacer(),
                if (earned) ...[
                  Text(
                    description,
                    style: theme.textTheme.labelSmall,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  const Icon(Icons.check_circle, color: BrandColors.correct, size: 18),
                ] else if (pr != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: pr.ratio,
                      minHeight: 5,
                      color: BrandColors.gold,
                      backgroundColor: BrandColors.border,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text('${pr.done} من ${pr.goal} ${pr.unit}', style: theme.textTheme.labelSmall, textAlign: TextAlign.center),
                ] else
                  Text(
                    description,
                    style: theme.textTheme.labelSmall,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
