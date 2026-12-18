import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_quiz/app.dart';
import 'package:quran_quiz/data/local_store.dart';
import 'package:quran_quiz/ui/challenge_screen.dart';
import 'package:quran_quiz/ui/extras.dart';
import 'package:quran_quiz/ui/appearance.dart';
import 'package:quran_quiz/ui/settings_screen.dart';
import 'package:quran_quiz/ui/summary_screen.dart';
import 'package:quran_quiz/ui/notebook_screen.dart';
import 'package:quran_quiz/ui/profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quran_quiz/data/models.dart';
import 'package:quran_quiz/ui/home_screen.dart';
import 'package:quran_quiz/ui/leaderboard_screen.dart';
import 'package:quran_quiz/ui/round_chrome.dart';
import 'package:quran_quiz/ui/round_screen.dart';

import 'fake_api.dart';
import 'long_questions.dart';

Widget wrap(Widget child) => MaterialApp(locale: const Locale('ar'), home: child);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStore.resetForTests();
    Sfx.enabled = false;
    AppSettings.instance.reset();
  });

  // شاشة هاتف (390×844) بدل سطح الاختبار الافتراضي.
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('a new player picks a name and reaches the home screen', (tester) async {
    phone(tester);
    final api = FakeGameApi();
    await tester.pumpWidget(QuizApp(api: api));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'ا');
    await tester.tap(find.text('ابدأ'));
    await tester.pumpAndSettle();
    expect(find.text('الاسم من حرفين إلى 24 حرفًا'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'أحمد');
    await tester.tap(find.text('ابدأ'));
    await tester.pumpAndSettle();
    expect(find.text('أهلًا أحمد'), findsOneWidget);
    expect(find.text('مستواك: مبتدئ'), findsOneWidget);
    expect(find.text('جولة منوّعة'), findsOneWidget);
  });

  testWidgets('a returning player goes straight home, in right-to-left layout', (tester) async {
    await tester.pumpWidget(
      QuizApp(
        api: FakeGameApi(
          player: const Player(name: 'سارة', level: 'intermediate'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('أهلًا سارة'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('أهلًا سارة'))), TextDirection.rtl);
  });

  testWidgets('a full round: answer, see the benefit and source, then the summary', (tester) async {
    phone(tester);
    final api = FakeGameApi(promoteTo: 'intermediate');
    await tester.pumpWidget(wrap(RoundScreen(api: api, categoryId: null)));
    await tester.pump();
    await tester.pump();

    expect(find.bySemanticsLabel('السؤال 1 من 3'), findsOneWidget);
    await tester.tap(find.text('السيد الذي تصمد إليه الخلائق'));
    await tester.pump();
    await tester.pump();
    expect(find.text('إجابة صحيحة: 15 نقطة'), findsOneWidget);
    expect(find.text('فائدة السؤال 1'), findsOneWidget);
    expect(find.text('المصدر: تفسير السعدي، تفسير الآية 112:1'), findsOneWidget);

    await tester.tap(find.text('السؤال التالي (2 من 3)'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('خطأ'));
    await tester.pump();
    await tester.pump();
    expect(find.text('إجابة غير صحيحة'), findsOneWidget);
    expect(find.text('صواب'), findsOneWidget); // الإجابة الصحيحة تُعرض

    await tester.tap(find.textContaining('السؤال التالي'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('تأكيد الترتيب'));
    await tester.pump();
    await tester.pump();
    expect(api.answers, [
      0,
      false,
      ['الأول', 'الثاني', 'الثالث'],
    ]);

    await tester.tap(find.text('عرض النتيجة'));
    await tester.pumpAndSettle();
    expect(find.text('30'), findsOneWidget);
    expect(find.text('2 إجابات صحيحة من 3'), findsOneWidget);
    expect(find.textContaining('انتقلت إلى المستوى «متوسط»'), findsOneWidget);
    // مراجعة الخطأ الوحيد، وزرّا الإعادة والمشاركة.
    await tester.scrollUntilVisible(find.text('راجع ما فاتك (1)'), 200);
    expect(find.text('راجع ما فاتك (1)'), findsOneWidget);
    expect(find.text('جولة أخرى'), findsOneWidget);
    expect(find.text('شارك نتيجتك'), findsOneWidget);
  });

  testWidgets('when the 20 seconds run out the question times out', (tester) async {
    phone(tester);
    final api = FakeGameApi();
    await tester.pumpWidget(wrap(RoundScreen(api: api, categoryId: 1)));
    await tester.pump();
    await tester.pump();
    expect(find.byType(TimerBar), findsOneWidget);
    expect(find.text('00:20'), findsOneWidget);

    await tester.pump(const Duration(seconds: 10));
    expect(find.text('00:10'), findsOneWidget);
    await tester.pump(const Duration(seconds: 11));
    await tester.pump();
    expect(api.answers, [null]);
    expect(find.text('انتهى الوقت'), findsOneWidget);
  });

  testWidgets('a player reports a mistake from the answer screen', (tester) async {
    phone(tester);
    final api = FakeGameApi();
    await tester.pumpWidget(wrap(RoundScreen(api: api, categoryId: null)));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('الخالق'));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byTooltip('إبلاغ عن خطأ في هذا السؤال'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'الخيارات متشابهة');
    await tester.tap(find.text('إرسال'));
    await tester.pumpAndSettle();
    expect(api.reports, ['q1: الخيارات متشابهة']);
    expect(find.textContaining('وصل البلاغ'), findsOneWidget);
  });

  testWidgets('the leaderboard switches between weekly and all-time and marks me', (tester) async {
    await tester.pumpWidget(wrap(LeaderboardScreen(api: FakeGameApi())));
    await tester.pumpAndSettle();
    expect(find.text('أنا (أنت)'), findsOneWidget);
    expect(find.textContaining('تبدأ لوحة الأسبوع من جديد كل جمعة'), findsOneWidget);
    // سطر طريقة حساب النقاط، وبطاقة «مركزك» الثابتة.
    expect(find.textContaining('بحسب صعوبة السؤال'), findsOneWidget);
    expect(find.bySemanticsLabel('مركزك 2، 120 نقطة'), findsOneWidget);

    await tester.tap(find.text('كل الأوقات'));
    await tester.pumpAndSettle();
    expect(find.text('أنا دائمًا (أنت)'), findsOneWidget);
  });

  testWidgets('after answering, the question and options stay, with the right and wrong choices marked', (tester) async {
    phone(tester);
    await tester.pumpWidget(wrap(RoundScreen(api: FakeGameApi(), categoryId: null)));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('الخالق'));
    await tester.pump();
    await tester.pump();

    expect(find.text('ما معنى «الصمد» في قوله تعالى: ﴿الله الصمد﴾؟'), findsOneWidget);
    expect(find.text('الخالق'), findsOneWidget);
    expect(find.bySemanticsLabel('السيد الذي تصمد إليه الخلائق، الإجابة الصحيحة'), findsOneWidget);
    // البند 15: الخياران الآخران يبقيان ظاهرين للمقارنة، والحالة نص وأيقونة مع اللون (البند 14).
    expect(find.text('الرزاق'), findsOneWidget);
    expect(find.text('القريب'), findsOneWidget);
    expect(find.textContaining('الإجابة الصحيحة', findRichText: true), findsOneWidget);
    expect(find.textContaining(RegExp(r'اختيارك$'), findRichText: true), findsOneWidget);
    expect(find.bySemanticsLabel('الخالق، اختيارك غير صحيح'), findsOneWidget);
    expect(find.text('إجابة غير صحيحة'), findsOneWidget);
  });

  testWidgets('leaving a round in the middle asks for confirmation', (tester) async {
    phone(tester);
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        home: const Scaffold(body: Text('الرئيسية')),
      ),
    );
    nav.currentState!.push(MaterialPageRoute(builder: (_) => RoundScreen(api: FakeGameApi(), categoryId: null)));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byTooltip('خروج من الجولة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('الخروج من الجولة؟'), findsOneWidget);
    await tester.tap(find.text('متابعة اللعب'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('ما معنى «الصمد» في قوله تعالى: ﴿الله الصمد﴾؟'), findsOneWidget);

    await tester.tap(find.byTooltip('خروج من الجولة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('خروج'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('الرئيسية'), findsOneWidget);
  });

  test('the weekly board resets on Friday', () {
    expect(daysUntilFriday(DateTime(2026, 12, 4)), 0); // جمعة
    expect(daysUntilFriday(DateTime(2026, 12, 5)), 6); // سبت
    expect(daysUntilFriday(DateTime(2026, 12, 7)), 4); // اثنين
  });

  testWidgets('the daily challenge doubles points and shows on the results', (tester) async {
    phone(tester);
    final api = FakeGameApi();
    await tester.pumpWidget(wrap(RoundScreen(api: api, categoryId: null, kind: 'daily')));
    await tester.pump();
    await tester.pump();
    expect(find.bySemanticsLabel('السؤال 1 من 3'), findsOneWidget);
    await tester.tap(find.text('السيد الذي تصمد إليه الخلائق'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.textContaining('السؤال التالي'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('صواب'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.textContaining('السؤال التالي'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('تأكيد الترتيب'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('عرض النتيجة'));
    await tester.pumpAndSettle();
    expect(find.text('نتيجة تحدي اليوم'), findsOneWidget);
    expect(find.text('90'), findsOneWidget); // 45 × 2
    expect(find.text('نقاط تحدي اليوم مضاعفة'), findsOneWidget);
    expect(find.text('شارة جديدة!'), findsOneWidget);
    expect(find.text('تحدَّ صديقًا بالأسئلة نفسها'), findsOneWidget);
  });

  testWidgets('a challenge link shows the sender and starts the same questions', (tester) async {
    phone(tester);
    final api = FakeGameApi(
      player: const Player(name: 'سارة', level: 'beginner'),
    );
    await tester.pumpWidget(wrap(ChallengeScreen(api: api, sourceRoundId: 'src')));
    await tester.pumpAndSettle();
    expect(find.text('خالد يتحدّاك!'), findsOneWidget);
    await tester.tap(find.text('اقبل التحدي'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.bySemanticsLabel('السؤال 1 من 3'), findsOneWidget);
  });

  testWidgets('the profile shows level progress, stats and badges', (tester) async {
    phone(tester);
    await tester.pumpWidget(wrap(ProfileScreen(api: FakeGameApi())));
    await tester.pumpAndSettle();
    expect(find.text('الطريق إلى مستوى «متوسط»'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);
    expect(find.textContaining('الشارات (2 من'), findsOneWidget);
  });

  testWidgets('the notebook lists missed questions with their benefit', (tester) async {
    phone(tester);
    await tester.pumpWidget(wrap(NotebookScreen(api: FakeGameApi())));
    await tester.pumpAndSettle();
    expect(find.text('السيد الذي تصمد إليه الخلائق'), findsOneWidget);
    expect(find.text('فائدة الصمد'), findsOneWidget);
  });

  testWidgets('a very large system font is capped, so the answer screen still fits a phone', (tester) async {
    phone(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      QuizApp(
        api: FakeGameApi(
          player: const Player(name: 'سارة', level: 'beginner'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(MediaQuery.textScalerOf(tester.element(find.text('أهلًا سارة'))).scale(10), 12);
  });

  testWidgets('settings: a ready-made avatar, 30 seconds, night mode and a larger font', (tester) async {
    phone(tester);
    final api = FakeGameApi(
      player: const Player(name: 'سارة', level: 'beginner'),
    );
    await tester.pumpWidget(QuizApp(api: api));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('إعداداتي'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('صورة جاهزة 3'));
    await tester.pumpAndSettle();
    expect(api.avatar, 'p3');

    await tester.tap(find.text('30 ثانية'));
    await tester.pumpAndSettle();
    expect(api.timeLimit, 30);

    await tester.scrollUntilVisible(find.text('الوضع الليلي'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SwitchListTile, 'الوضع الليلي'));
    await tester.pumpAndSettle();
    expect(AppSettings.instance.dark, isTrue);
    expect(Theme.of(tester.element(find.text('الوضع الليلي'))).brightness, Brightness.dark);

    await tester.scrollUntilVisible(find.text('كبير'), 200);
    await tester.tap(find.text('كبير'));
    await tester.pumpAndSettle();
    expect(MediaQuery.textScalerOf(tester.element(find.text('كبير'))).scale(10), closeTo(11.5, 0.01));
  });

  testWidgets('sharing opens a sheet with apps and copy, on any device', (tester) async {
    phone(tester);
    await tester.pumpWidget(
      wrap(
        SummaryScreen(
          summary: const RoundSummary(score: 40, correct: 4, total: 5, roundId: 'r1'),
          api: FakeGameApi(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('تحدَّ صديقًا بالأسئلة نفسها'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('واتساب'), findsOneWidget);
    expect(find.bySemanticsLabel('نسخ'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('نسخ'));
    await tester.pumpAndSettle();
    expect(find.text('نُسخ النص والرابط، الصقه حيث تريد'), findsOneWidget);
  });

  // البند 1: أطول سؤال في البنك وأطول خيارات يظهران كاملين دون قص على أصغر شاشة جوال شائعة.
  for (final (w, h) in [(360.0, 640.0), (390.0, 844.0)]) {
    testWidgets('the longest questions in the bank fit a ${w.toInt()}x${h.toInt()} screen without clipping', (tester) async {
      tester.view.physicalSize = Size(w * 3, h * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final api = FakeGameApi(questions: longQuestions);
      await tester.pumpWidget(wrap(RoundScreen(api: api, categoryId: null)));
      await tester.pump();
      await tester.pump();
      for (final (i, q) in longQuestions.indexed) {
        expect(tester.takeException(), isNull);
        final frame = tester.getRect(find.byType(QuestionFrame));
        expect(frame.left, greaterThanOrEqualTo(0));
        expect(frame.right, lessThanOrEqualTo(w));
        // النص كله داخل البطاقة، والخيار الأخير فوق الشريط السفلي.
        final prompt = tester.getRect(find.byWidgetPredicate((x) => x is RichText && x.text.toPlainText() == q.prompt));
        expect(frame.contains(prompt.topLeft) && frame.contains(prompt.bottomRight), isTrue, reason: 'السؤال ${i + 1} داخل البطاقة');
        final lastOption = q.type == 'true_false' ? 'خطأ' : q.options!.last;
        expect(tester.getRect(find.text(lastOption)).bottom, lessThan(h));
        await tester.tap(find.text(q.type == 'true_false' ? 'صواب' : q.options!.first));
        await tester.pump();
        await tester.pump();
        if (i < longQuestions.length - 1) {
          await tester.tap(find.textContaining('السؤال التالي'));
          await tester.pump();
          await tester.pump();
        }
      }
    });
  }
}
