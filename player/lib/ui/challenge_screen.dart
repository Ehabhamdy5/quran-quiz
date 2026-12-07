import 'package:material_ui/material_ui.dart';

import '../data/game_api.dart';
import '../data/models.dart';
import 'brand.dart';
import 'round_screen.dart';

/// رابط تحدٍّ من صديق: من أرسله ونتيجته، ثم بدء الجولة بالأسئلة نفسها.
class ChallengeScreen extends StatefulWidget {
  const ChallengeScreen({super.key, required this.api, required this.sourceRoundId});
  final GameApi api;
  final String sourceRoundId;

  @override
  State<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends State<ChallengeScreen> {
  late final Future<ChallengeInfo> _info = _load();

  Future<ChallengeInfo> _load() async {
    try {
      return await widget.api.challengeInfo(widget.sourceRoundId);
    } on GameException {
      rethrow;
    } catch (_) {
      throw GameException('رابط التحدي غير صالح');
    }
  }

  void _start() => Navigator.of(context).pushReplacement(
    MaterialPageRoute(
      builder: (_) => RoundScreen(api: widget.api, categoryId: null, kind: 'challenge', challengeId: widget.sourceRoundId),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('تحدي صديق')),
      body: SafeArea(
        child: FutureBuilder<ChallengeInfo>(
          future: _info,
          builder: (context, snap) {
            if (snap.hasError) {
              return _Message(icon: Icons.link_off, text: '${snap.error}');
            }
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final c = snap.data!;
            if (c.isMine) {
              return const _Message(icon: Icons.send, text: 'هذا تحديك أنت. أرسل الرابط لصديق ليجيب عن الأسئلة نفسها.');
            }
            if (c.played) {
              return _Message(icon: Icons.check_circle_outline, text: 'خضت هذا التحدي من قبل، ونتيجتك ${c.myScore ?? 0} نقطة.');
            }
            return Readable(
              maxWidth: 520,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Center(child: Icon(Icons.sports_kabaddi, size: 64, color: BrandColors.gold)),
                  const SizedBox(height: 12),
                  Text('${c.sender.name} يتحدّاك!', style: theme.textTheme.headlineMedium, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text(
                    'حصل على ${c.sender.score} نقطة (${c.sender.correct} من ${c.sender.total})'
                    '${c.categoryId == null ? '' : ' في «${categoryNames[c.categoryId]}»'}. '
                    'أجب عن الأسئلة نفسها وقارن نتيجتك بنتيجته.',
                    style: theme.textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(onPressed: _start, icon: const Icon(Icons.play_arrow_rounded), label: const Text('اقبل التحدي')),
                  const SizedBox(height: 8),
                  TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('ليس الآن')),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: BrandColors.muted),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('إلى الرئيسية')),
        ],
      ),
    ),
  );
}
