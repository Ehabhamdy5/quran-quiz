import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_quiz/data/local_store.dart';
import 'package:quran_quiz/ui/appearance.dart';
import 'package:quran_quiz/ui/benefit_share.dart';
import 'package:quran_quiz/ui/extras.dart';
import 'package:quran_quiz/ui/notebook_screen.dart';
import 'package:quran_quiz/ui/round_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_api.dart';

Widget wrap(Widget child) => MaterialApp(locale: const Locale('ar'), home: child);

const _share = MethodChannel('dev.fluttercommunity.plus/share');
const _paths = MethodChannel('plugins.flutter.io/path_provider');

void main() {
  String? clipboard;
  final shared = <Map<Object?, Object?>>[];
  late Directory tmp;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStore.resetForTests();
    Sfx.enabled = false;
    AppSettings.instance.reset();
    clipboard = null;
    shared.clear();
    tmp = Directory.systemTemp.createTempSync('share');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard = (call.arguments as Map)['text'] as String?;
      return null;
    });
    messenger.setMockMethodCallHandler(_paths, (_) async => tmp.path);
  });

  tearDown(() {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    messenger.setMockMethodCallHandler(_paths, null);
    messenger.setMockMethodCallHandler(_share, null);
    tmp.deleteSync(recursive: true);
  });

  test('the shared text carries the whole benefit, its source and the game link', () {
    final text = benefitShareText('الصمد: السيد الذي تصمد إليه الخلائق.', 'تفسير السعدي، 112:2');
    expect(text, startsWith('الصمد: السيد الذي تصمد إليه الخلائق.'));
    expect(text, contains('المصدر: تفسير السعدي، 112:2'));
    expect(text, contains('اختبر معلوماتك القرآنية'));
  });

  testWidgets('after answering, the benefit card copies the benefit with its source', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(RoundScreen(api: FakeGameApi(), categoryId: null)));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('السيد الذي تصمد إليه الخلائق'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('نسخ'));
    await tester.pump();
    expect(clipboard, contains('فائدة السؤال 1'));
    expect(clipboard, contains('المصدر: تفسير السعدي، تفسير الآية 112:1'));
    expect(find.text('نُسخت الفائدة ومصدرها'), findsOneWidget);
  });

  testWidgets('sharing from the notebook sends a ready image with the text', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_share, (call) async {
      shared.add(call.arguments as Map<Object?, Object?>);
      return 'dev.fluttercommunity.plus/share/success';
    });
    await tester.pumpWidget(wrap(NotebookScreen(api: FakeGameApi())));
    await tester.pumpAndSettle();
    expect(find.text('نسخ'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('مشاركة'));
      for (var i = 0; i < 40 && shared.isEmpty; i++) {
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    expect(shared, hasLength(1));
    expect(shared.single['text'], contains('فائدة الصمد'));
    final paths = (shared.single['paths'] as List).cast<String>();
    expect(paths.single, endsWith('.png'));
    expect(File(paths.single).lengthSync(), greaterThan(1000));
  });

  testWidgets('where the browser cannot share, the benefit is copied instead', (tester) async {
    // بلا قناة مشاركة (كمتصفح لا يدعمها) يُنسخ النص ويُخبَر اللاعب.
    await tester.pumpWidget(wrap(NotebookScreen(api: FakeGameApi())));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('مشاركة'));
      for (var i = 0; i < 40 && clipboard == null; i++) {
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pump();
    expect(clipboard, contains('فائدة الصمد'));
    expect(find.text('لا يدعم هذا المتصفح المشاركة المباشرة، فنُسخت الفائدة ومصدرها'), findsOneWidget);
  });
}
