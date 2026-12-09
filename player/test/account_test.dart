import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_quiz/app.dart';
import 'package:quran_quiz/data/game_api.dart';
import 'package:quran_quiz/data/models.dart';
import 'package:quran_quiz/ui/profile_screen.dart';

import 'fake_api.dart';

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  test('account details are checked before sending', () {
    expect(validateAccount('not-an-email', '12345678'), 'اكتب بريدًا إلكترونيًّا صحيحًا');
    expect(validateAccount('a@b.co', '1234'), 'كلمة المرور من 8 أحرف على الأقل');
    expect(validateAccount(' a@b.co ', '12345678'), isNull);
  });

  testWidgets('a player saves their progress with email and password from the profile', (tester) async {
    phone(tester);
    final api = FakeGameApi(player: const Player(name: 'أحمد', level: 'beginner'));
    await tester.pumpWidget(MaterialApp(locale: const Locale('ar'), home: ProfileScreen(api: api)));
    await tester.pumpAndSettle();
    expect(find.text('مسيرتك على هذا الجهاز فقط'), findsOneWidget);

    await tester.tap(find.text('احفظ مسيرتي'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'البريد الإلكتروني'), 'ahmad@example.com');
    await tester.enterText(find.widgetWithText(TextField, 'كلمة المرور (8 أحرف على الأقل)'), 'short');
    await tester.tap(find.widgetWithText(FilledButton, 'احفظ مسيرتي').last);
    await tester.pumpAndSettle();
    expect(find.text('كلمة المرور من 8 أحرف على الأقل'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'كلمة المرور (8 أحرف على الأقل)'), 'secret-123');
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
    await tester.enterText(find.widgetWithText(TextField, 'البريد الإلكتروني'), 'saved@example.com');
    await tester.enterText(find.widgetWithText(TextField, 'كلمة المرور (8 أحرف على الأقل)'), 'wrong-pass');
    await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
    await tester.pumpAndSettle();
    expect(find.text('البريد أو كلمة المرور غير صحيحة'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'كلمة المرور (8 أحرف على الأقل)'), 'secret-123');
    await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
    await tester.pumpAndSettle();
    expect(api.accountEmail, 'saved@example.com');
    expect(find.textContaining('لاعب محفوظ'), findsWidgets);
  });
}
