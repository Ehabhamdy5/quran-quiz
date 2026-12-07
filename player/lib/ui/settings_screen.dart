import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/game_api.dart';
import '../data/models.dart';
import 'appearance.dart';
import 'avatars.dart';
import 'brand.dart';
import 'extras.dart';

/// إعداداتي: الصورة، ووقت السؤال (في الحساب)، والمظهر والخط وحجمه والصوت (على الجهاز).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.api, required this.player});
  final GameApi api;
  final Player player;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Player _player = widget.player;
  bool _busy = false;
  final _look = AppSettings.instance;

  Future<void> _run(Future<Player> Function() action, {String? done}) async {
    setState(() => _busy = true);
    try {
      final p = await action();
      if (!mounted) return;
      setState(() => _player = p);
      if (done != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
    } on GameException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024);
    if (file == null) return;
    await _run(() async {
      final png = await squarePng(await file.readAsBytes());
      return widget.api.uploadPhoto(png);
    }, done: 'رُفعت صورتك، وستظهر للآخرين بعد مراجعتها');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photo = _player.photoPath;
    return Scaffold(
      appBar: AppBar(
        title: const Text('إعداداتي'),
        bottom: _busy ? const PreferredSize(preferredSize: Size.fromHeight(3), child: LinearProgressIndicator(minHeight: 3)) : null,
      ),
      body: SafeArea(
        child: Readable(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              _Section(
                title: 'صورتي',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        PlayerAvatar(
                          name: _player.name,
                          avatar: _player.avatar,
                          photoUrl: photo == null ? null : widget.api.photoUrl(photo),
                          size: 64,
                          highlight: true,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_player.name, style: theme.textTheme.titleMedium),
                              Text(switch (_player.photoStatus) {
                                'pending' => 'صورتك المرفوعة بانتظار المراجعة، ويراها الآخرون بعد قبولها.',
                                'approved' => 'صورتك المرفوعة ظاهرة في لوحة المتصدرين.',
                                'rejected' => 'لم تُقبل الصورة المرفوعة، اختر صورة أخرى.',
                                _ => 'اختر صورة جاهزة أو ارفع صورتك.',
                              }, style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final id in avatarPresets.keys)
                          Semantics(
                            button: true,
                            selected: _player.avatar == id,
                            label: 'صورة جاهزة ${id.substring(1)}',
                            excludeSemantics: true,
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _busy ? null : () => _run(() => widget.api.updateSettings(avatar: id)),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: _player.avatar == id ? BrandColors.olive : Colors.transparent, width: 3),
                                ),
                                child: PlayerAvatar(name: _player.name, avatar: id, size: 48),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _busy ? null : _pickPhoto,
                            icon: const Icon(Icons.add_a_photo_outlined),
                            label: Text(photo == null ? 'ارفع صورتك' : 'غيّر صورتك'),
                          ),
                        ),
                        if (photo != null) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'حذف الصورة المرفوعة',
                            onPressed: _busy ? null : () => _run(widget.api.clearPhoto),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'تُصغَّر الصورة قبل رفعها، ولا تظهر لغيرك حتى يراجعها فريق مركز تفسير. تجنّب الصور غير اللائقة أو صور غيرك.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              _Section(
                title: 'وقت السؤال',
                subtitle: 'مكافأة السرعة تُحسب على أساس 20 ثانية دائمًا، فالوقت الأطول للتأمل لا لنقاط إضافية.',
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 15, label: Text('15 ثانية')),
                    ButtonSegment(value: 20, label: Text('20 ثانية')),
                    ButtonSegment(value: 30, label: Text('30 ثانية')),
                  ],
                  selected: {_player.timeLimit},
                  onSelectionChanged: _busy ? null : (s) => _run(() => widget.api.updateSettings(timeLimit: s.first)),
                ),
              ),
              _Section(
                title: 'الألوان',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final p in palettes)
                          ChoiceChip(
                            avatar: CircleAvatar(backgroundColor: p.primary, radius: 9),
                            label: Text(p.name),
                            selected: _look.paletteId == p.id,
                            onSelected: (_) => setState(() => _look.setPalette(p.id)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('الوضع الليلي'),
                      subtitle: const Text('خلفية داكنة مريحة للعين ليلًا'),
                      value: _look.dark,
                      onChanged: (v) => setState(() => _look.setDark(v)),
                    ),
                  ],
                ),
              ),
              _Section(
                title: 'الخط',
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final f in fontChoices.entries)
                      ChoiceChip(
                        label: Text(f.value, style: TextStyle(fontFamily: f.key)),
                        selected: _look.fontFamily == f.key,
                        onSelected: (_) => setState(() => _look.setFont(f.key)),
                      ),
                  ],
                ),
              ),
              _Section(
                title: 'حجم الخط',
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [for (final s in textSizeChoices.entries) ButtonSegment(value: s.key, label: Text(s.value.$1))],
                  selected: {_look.textSize},
                  onSelectionChanged: (s) => setState(() => _look.setTextSize(s.first)),
                ),
              ),
              _Section(
                title: 'الصوت',
                child: StatefulBuilder(
                  builder: (context, set) => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('المؤثرات الصوتية'),
                    value: !Sfx.muted,
                    onChanged: (v) async {
                      await Sfx.setMuted(!v);
                      set(() {});
                    },
                  ),
                ),
              ),
              Text('المظهر والخط والصوت تُحفظ على هذا الجهاز، والصورة ووقت السؤال في حسابك.', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.subtitle});
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (subtitle != null) ...[const SizedBox(height: 2), Text(subtitle!, style: Theme.of(context).textTheme.bodySmall)],
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    ),
  );
}
