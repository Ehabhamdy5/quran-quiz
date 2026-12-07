import 'package:material_ui/material_ui.dart';

import 'data/game_api.dart';
import 'ui/brand.dart';
import 'ui/start_screen.dart';

class QuizApp extends StatefulWidget {
  const QuizApp({super.key, required this.api, this.challengeId});
  final GameApi api;

  /// معرّف جولة من رابط ?challenge=… إن فُتح التطبيق به.
  final String? challengeId;

  @override
  State<QuizApp> createState() => _QuizAppState();
}

class _QuizAppState extends State<QuizApp> {
  final _settings = AppSettings.instance;

  @override
  void initState() {
    super.initState();
    _settings.addListener(_onSettings);
  }

  @override
  void dispose() {
    _settings.removeListener(_onSettings);
    super.dispose();
  }

  /// الألوان والخط تُقرأ عند البناء، فنعيد بناء كل الشاشات المفتوحة دون أن نفقد مكان اللاعب.
  void _onSettings() {
    setState(() {});
    void rebuild(Element e) {
      e.markNeedsBuild();
      e.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'اختبر معلوماتك القرآنية',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildBrandTheme(),
      builder: (context, child) {
        // تكبير الخط في إعدادات الجهاز يُحترم حتى 20% فقط (أكثر منه يضاعف النصوص ويخنق شاشة الجوال)،
        // ثم يُضرب في حجم الخط الذي اختاره اللاعب.
        final system = MediaQuery.textScalerOf(context).scale(1).clamp(0.85, 1.2);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(system * _settings.textScale)),
          child: child!,
        );
      },
      home: StartScreen(api: widget.api, challengeId: widget.challengeId),
    );
  }
}
