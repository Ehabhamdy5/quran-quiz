import 'package:material_ui/material_ui.dart';

import '../data/game_api.dart';
import '../data/models.dart';
import 'avatars.dart';
import 'brand.dart';
import 'extras.dart';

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
                  Text(
                    'تترقّى بعد ${p.promoteNeeded} جولات متتالية بدقة 80% فأكثر. أنجزت ${p.promoteProgress} منها.',
                    style: theme.textTheme.bodySmall,
                  ),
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
            _Stat(
              icon: Icons.bolt,
              label: 'متوسط زمن الإجابة',
              value: p.avgSeconds == null ? '—' : '${p.avgSeconds!.toStringAsFixed(1)} ث',
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text('الشارات (${earned.length} من ${badgeInfo.length})', style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        // المكتسبة أولًا.
        for (final e in [
          ...badgeInfo.entries.where((e) => earned.contains(e.key)),
          ...badgeInfo.entries.where((e) => !earned.contains(e.key)),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _BadgeRow(id: e.key, name: e.value.$1, description: e.value.$2, earned: earned.contains(e.key)),
          ),
      ],
    );
  }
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

class _BadgeRow extends StatelessWidget {
  const _BadgeRow({required this.id, required this.name, required this.description, required this.earned});
  final String id;
  final String name;
  final String description;
  final bool earned;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$name، $description، ${earned ? 'حصلت عليها' : 'لم تحصل عليها بعد'}',
    excludeSemantics: true,
    child: Opacity(
      opacity: earned ? 1 : 0.55,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: earned ? BrandColors.goldBright : BrandColors.border,
                child: Icon(earned ? badgeIcon(id) : Icons.lock_outline, color: earned ? BrandColors.oliveDark : BrandColors.muted),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    Text(description, style: TextStyle(fontSize: 13, color: BrandColors.muted)),
                  ],
                ),
              ),
              if (earned) const Icon(Icons.check_circle, color: BrandColors.correct),
            ],
          ),
        ),
      ),
    ),
  );
}
