import 'package:material_ui/material_ui.dart';

import 'data/game_api.dart';
import 'ui/brand.dart';
import 'ui/start_screen.dart';

class QuizApp extends StatelessWidget {
  const QuizApp({super.key, required this.api, this.challengeId});
  final GameApi api;

  /// معرّف جولة من رابط ?challenge=… إن فُتح التطبيق به.
  final String? challengeId;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'اختبر معلوماتك القرآنية',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildBrandTheme(),
      // تكبير الخط في إعدادات الجهاز يُحترم حتى 20% فقط؛ أكثر من ذلك يضاعف النصوص ويخنق الشاشة على الجوال.
      builder: (context, child) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2, child: child!),
      home: StartScreen(api: api, challengeId: challengeId),
    );
  }
}
