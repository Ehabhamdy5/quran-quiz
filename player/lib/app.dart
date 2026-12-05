import 'package:material_ui/material_ui.dart';

import 'data/game_api.dart';
import 'ui/brand.dart';
import 'ui/start_screen.dart';

class QuizApp extends StatelessWidget {
  const QuizApp({super.key, required this.api});
  final GameApi api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'اختبر معلوماتك القرآنية',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildBrandTheme(),
      home: StartScreen(api: api),
    );
  }
}
