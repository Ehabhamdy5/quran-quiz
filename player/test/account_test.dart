import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_quiz/app.dart';
import 'package:quran_quiz/data/game_api.dart';
import 'package:quran_quiz/data/local_store.dart';
import 'package:quran_quiz/data/models.dart';
import 'package:quran_quiz/ui/profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quran_quiz/ui/brand.dart';

import 'fake_api.dart';

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// حقل النص الذي تسميته [label] (التسمية فوق الحقل لا داخله).
Finder field(String label) => find.descendant(of: find.widgetWithText(LabeledField, label), matching: find.byType(TextField));

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStore.resetForTests();
  });

  test('account details are checked before sending', () {
    expect(validateAccount('not-an-email', '12345678'), 'اكتب بريدًا إلكترونيًّا صحيحًا');
    expect(validateAccount('a@b.co', '1234'), 'كلمة المرور من 8 أحرف على الأقل');
    expect(validateAccount(' a@b.co ', '12345678'), isNull);
  });

  testWidgets('a player saves their progress with email and password from the profile', (tester) async {
    phone(tester);
    final api = FakeGameApi(
      player: const Player(name: 'أحمد', level: 'beginner'),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        home: ProfileScreen(api: api),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('مسيرتك على هذا الجهاز فقط'), findsOneWidget);

    await tester.tap(find.text('احفظ مسيرتي'));
    await tester.pumpAndSettle();
    await tester.enterText(field('البريد الإلكتروني'), 'ahmad@example.com');
    await tester.enterText(field('كلمة المرور (8 أحرف على الأقل)'), 'short');
    await tester.tap(find.widgetWithText(FilledButton, 'احفظ مسيرتي').last);
    await tester.pumpAndSettle();
    expect(find.text('كلمة المرور من 8 أحرف على الأقل'), findsOneWidget);

    await tester.enterText(field('كلمة المرور (8 أحرف على الأقل)'), 'secret-123');
    await tester.tap(find.widgetWithText(FilledButton, 'احفظ مسيرتي').last);
    await tester.pumpAndSettle();
    expect(api.accountEmail, 'ahmad@example.com');
    expect(find.text('مسيرتك محفوظة'), findsOneWidget);
    expect(find.text('ahmad@example.com'), findsOneWidget);
  });

  testWidgets('on a new device a player signs in and reaches their saved profile', (tester) async {
    phone(tester);
    final api = FakeGameApi()..accounts['saved@example.com'] = 'secret-123';
    await tester.pumpWidget(QuizApp(api: api));
    await tester.pumpAndSettle();

    await tester.tap(find.text('لدي حساب محفوظ؟ ادخل به'));
    await tester.pumpAndSettle();
    await tester.enterText(field('البريد الإلكتروني'), 'saved@example.com');
    await tester.enterText(field('كلمة المرور (8 أحرف على الأقل)'), 'wrong-pass');
    await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
    await tester.pumpAndSettle();
    expect(find.text('البريد أو كلمة المرور غير صحيحة'), findsOneWidget);

    await tester.enterText(field('كلمة المرور (8 أحرف على الأقل)'), 'secret-123');
    await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
    await tester.pumpAndSettle();
    expect(api.accountEmail, 'saved@example.com');
    expect(find.textContaining('لاعب محفوظ'), findsWidgets);
  });

  testWidgets('a player deletes their data after confirming, and the app starts over', (tester) async {
    phone(tester);
    SharedPreferences.setMockInitialValues({'best_all': 120, 'best_overall': 120, 'last_score': 90, 'look_theme': 'dark'});
    LocalStore.resetForTests();
    final api =
        FakeGameApi(
            player: const Player(name: 'أحمد', level: 'beginner'),
          )
          ..email = 'ahmad@example.com'
          ..accounts['ahmad@example.com'] = 'secret-123';
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        home: ProfileScreen(api: api),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('احذف بياناتي'), 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('احذف بياناتي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('احذف بياناتي'));
    await tester.pumpAndSettle();
    expect(find.text('حذف بياناتك نهائيًّا؟'), findsOneWidget);
    expect(find.textContaining('وحسابك المحفوظ ببريدك'), findsOneWidget);

    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(api.deleted, isFalse);

    await tester.tap(find.text('احذف بياناتي'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'احذف'));
    await tester.pumpAndSettle();

    expect(api.deleted, isTrue);
    expect(api.accountEmail, isNull);
    final store = await LocalStore.open();
    expect(store.bestOverall, isNull);
    expect(store.lastScore, isNull);
    expect(store.appearance('theme'), 'dark');
    expect(find.byType(ProfileScreen), findsNothing);
  });

  testWidgets('if deleting fails the player stays and sees why', (tester) async {
    phone(tester);
    final api = FakeGameApi(
      player: const Player(name: 'أحمد', level: 'beginner'),
    )..deleteError = 'تعذّر حذف بياناتك الآن، حاول مرة أخرى';
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        home: ProfileScreen(api: api),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('احذف بياناتي'), 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('احذف بياناتي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('احذف بياناتي'));
    await tester.pumpAndSettle();
    expect(find.textContaining('وحسابك المحفوظ ببريدك'), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, 'احذف'));
    await tester.pumpAndSettle();

    expect(api.deleted, isFalse);
    expect(find.text('تعذّر حذف بياناتك الآن، حاول مرة أخرى'), findsOneWidget);
    expect(find.byType(ProfileScreen), findsOneWidget);
  });
}
