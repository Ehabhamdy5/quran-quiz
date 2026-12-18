// لقطات شاشة للمراجعة البصرية، لا تعمل في الاختبارات العادية.
// شغّلها هكذا: flutter test --run-skipped --tags screenshots --update-goldens test/screenshots_test.dart
// فتُحفظ الصور في test/shots/ (المجلد متجاهل في git).
@Tags(['screenshots'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_quiz/data/local_store.dart';
import 'package:quran_quiz/data/models.dart';
import 'package:quran_quiz/ui/benefit_share.dart';
import 'package:quran_quiz/ui/brand.dart';
import 'package:quran_quiz/ui/extras.dart';
import 'package:quran_quiz/ui/home_screen.dart';
import 'package:quran_quiz/ui/leaderboard_screen.dart';
import 'package:quran_quiz/ui/notebook_screen.dart';
import 'package:quran_quiz/ui/round_screen.dart';
import 'package:quran_quiz/ui/start_screen.dart';
import 'package:quran_quiz/ui/summary_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_api.dart';
import 'long_questions.dart';

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> assets) async {
    final loader = FontLoader(name);
    for (final a in assets) {
      loader.addFont(rootBundle.load(a));
    }
    await loader.load();
  }

  await family('Tajawal', ['assets/fonts/Tajawal-Regular.ttf', 'assets/fonts/Tajawal-Medium.ttf', 'assets/fonts/Tajawal-Bold.ttf']);
  await family('Amiri', ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf']);
  await family('AmiriQuran', ['assets/fonts/AmiriQuran.ttf']);
  final sdk = Platform.environment['FLUTTER_ROOT'];
  if (sdk != null) {
    final icons = File('$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      final loader = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
      await loader.load();
    }
  }
}

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  debugShowCheckedModeBanner: false,
  theme: buildBrandTheme(),
  home: child,
);

void main() {
  setUpAll(_loadFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStore.resetForTests();
    Sfx.enabled = false;
    AppSettings.instance.reset();
  });

  void phone(WidgetTester tester, {double height = 844}) {
    tester.view.physicalSize = Size(390 * 3, height * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Future<void> shot(String name) => expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/$name.png'));

  final player = const Player(name: 'إيهاب', level: 'intermediate');

  testWidgets('start', (tester) async {
    phone(tester);
    await tester.pumpWidget(_app(StartScreen(api: FakeGameApi())));
    await tester.pumpAndSettle();
    await shot('01-start');
  });

  testWidgets('home', (tester) async {
    phone(tester, height: 1250);
    await tester.pumpWidget(
      _app(
        HomeScreen(
          api: FakeGameApi(player: player),
          player: player,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await shot('02-home');
  });

  for (final (name, questions) in [('03-question', FakeGameApi.defaultQuestions), ('04-longest-question', longQuestions)]) {
    testWidgets(name, (tester) async {
      phone(tester, height: 740);
      final api = FakeGameApi(player: player, questions: questions);
      await tester.pumpWidget(_app(RoundScreen(api: api, categoryId: 1)));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      await shot(name);
      await tester.pump(const Duration(seconds: 13));
      await shot('$name-last-seconds');
    });
  }

  testWidgets('feedback', (tester) async {
    phone(tester);
    final api = FakeGameApi(player: player, questions: longQuestions);
    await tester.pumpWidget(_app(RoundScreen(api: api, categoryId: 1)));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.textContaining('ثمانية'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await shot('05-feedback-correct');
    await tester.tap(find.textContaining('السؤال التالي'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.textContaining('سأله المشركون'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await shot('06-feedback-wrong');
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('results', (tester) async {
    phone(tester, height: 1100);
    final api = FakeGameApi(player: player)
      ..correct = 2
      ..score = 45;
    final summary = await api.finishRound('r1');
    await tester.pumpWidget(_app(SummaryScreen(summary: summary, api: api, categoryId: 1)));
    await tester.pump(const Duration(seconds: 3));
    await shot('07-results');
  });

  testWidgets('leaderboard', (tester) async {
    phone(tester);
    await tester.pumpWidget(_app(LeaderboardScreen(api: FakeGameApi(player: player))));
    await tester.pumpAndSettle();
    await shot('08-leaderboard');
  });

  testWidgets('notebook', (tester) async {
    phone(tester);
    await tester.pumpWidget(_app(NotebookScreen(api: FakeGameApi(player: player))));
    await tester.pumpAndSettle();
    await shot('09-notebook');
  });

  testWidgets('benefit image', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 450 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        const BenefitImageCard(
          benefit: 'في الأنصار، كانوا يتحرجون من الطواف بين الصفا والمروة لأنهما كانا من شعائر الجاهلية، فنزل قوله تعالى ﴿إن الصفا والمروة من شعائر الله﴾.',
          source: 'صحيح البخاري، كتاب التفسير، حديث عائشة رضي الله عنها',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await shot('10-benefit-image');
  });
}
