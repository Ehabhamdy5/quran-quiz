import 'package:material_ui/material_ui.dart';

import '../data/game_api.dart';
import '../data/models.dart';
import 'account_sheet.dart';
import 'brand.dart';
import 'extras.dart';
import 'home_screen.dart';

/// أول تشغيل: دخول مجهول، ثم اختيار اسم يظهر في لوحات المتصدرين.
class StartScreen extends StatefulWidget {
  const StartScreen({super.key, required this.api, this.challengeId});
  final GameApi api;
  final String? challengeId;

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  final _name = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    try {
      await widget.api.ensureSession();
      final p = await widget.api.currentPlayer();
      if (p != null) return _goHome(p);
    } on GameException catch (e) {
      _error = e.message;
    }
    if (mounted) setState(() => _loading = false);
  }

  void _goHome(Player p) {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => HomeScreen(api: widget.api, player: p, challengeId: widget.challengeId),
      ),
    );
  }

  Future<void> _register() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      _goHome(await widget.api.register(_name.text));
    } on GameException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signIn() async {
    if (await showAccountSheet(context, widget.api, signIn: true) != 'signedIn' || !mounted) return;
    setState(() => _loading = true);
    await _boot();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: PatternBackground(
        child: SafeArea(
          child: Center(
            child: _loading
                ? const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BrandMark(size: 72),
                      SizedBox(height: 16),
                      SizedBox(width: 160, child: LinearProgressIndicator()),
                    ],
                  )
                : SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Center(child: BrandMark(size: 80)),
                            const SizedBox(height: 16),
                            Text('اختبر معلوماتك القرآنية', style: theme.textTheme.headlineMedium, textAlign: TextAlign.center),
                            const SizedBox(height: 8),
                            Text(
                              'أسئلة في التفسير ومعاني الكلمات وقصص القرآن.',
                              style: theme.textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: const [
                                _Fact(icon: Icons.quiz_outlined, text: '10 أسئلة'),
                                _Fact(icon: Icons.timer_outlined, text: '20 ثانية للسؤال'),
                                _Fact(icon: Icons.category_outlined, text: '8 تصنيفات'),
                              ],
                            ),
                            const SizedBox(height: 24),
                            LabeledField(
                              label: 'اسمك في لوحة المتصدرين',
                              field: TextField(
                                controller: _name,
                                maxLength: 24,
                                textInputAction: TextInputAction.go,
                                decoration: const InputDecoration(hintText: 'اكتب اسمك', prefixIcon: Icon(Icons.person_outline)),
                                onSubmitted: (_) => _register(),
                              ),
                            ),
                            if (_error != null) Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                            const SizedBox(height: 12),
                            FilledButton(onPressed: _saving ? null : _register, child: const Text('ابدأ')),
                            const SizedBox(height: 4),
                            TextButton.icon(
                              onPressed: _saving ? null : _signIn,
                              icon: const Icon(Icons.login),
                              label: const Text('لدي حساب محفوظ؟ ادخل به'),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'جميع الأسئلة وأجوبتها موثّقة بمصادرها المعتمدة',
                              style: theme.textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: BrandColors.card,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: BrandColors.border),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: BrandColors.olive),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      ],
    ),
  );
}
