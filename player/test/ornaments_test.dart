import 'package:flutter_test/flutter_test.dart';
import 'package:quran_quiz/ui/ornaments.dart';

void main() {
  test('an ayah at the end of the question moves into the frame', () {
    final s = splitAyah('ما معنى «الصمد» في قوله تعالى: ﴿الله الصمد﴾؟');
    expect(s.ayah, '﴿الله الصمد﴾');
    expect(s.question, 'ما معنى «الصمد» في قوله تعالى؟');
    expect(splitAyah('من القائل: ﴿كلا إن معي ربي سيهدين﴾؟').question, 'من القائل؟');
  });

  test('«قال تعالى: ﴿…﴾. سؤال» keeps the question after the ayah', () {
    final s = splitAyah('قال تعالى: ﴿ونحن نسبح بحمدك ونقدس لك﴾. من القائل؟');
    expect(s.ayah, '﴿ونحن نسبح بحمدك ونقدس لك﴾');
    expect(s.question, 'من القائل؟');
  });

  test('an ayah in the middle of a sentence stays in place', () {
    const p = 'القائل: ﴿سبحانك لا علم لنا﴾ هم الملائكة.';
    expect(splitAyah(p).ayah, isNull);
    expect(splitAyah(p).question, p);
    expect(splitAyah('سُمّي النجم طارقًا لأنه يطرق ليلًا.').ayah, isNull);
  });

  test('medals follow accuracy', () {
    expect(medalFor(10, 10), MedalTier.gold);
    expect(medalFor(9, 10), MedalTier.gold);
    expect(medalFor(7, 10), MedalTier.silver);
    expect(medalFor(5, 10), MedalTier.bronze);
    expect(medalFor(4, 10), MedalTier.none);
  });

  test('the tabular hijri date is close enough for seasons', () {
    final ramadan = hijriOf(DateTime(2026, 2, 25)); // رمضان 1447
    expect((ramadan.year, ramadan.month), (1447, 9));
    final hajj = hijriOf(DateTime(2026, 5, 27)); // ذو الحجة 1447
    expect((hajj.year, hajj.month), (1447, 12));
  });
}
