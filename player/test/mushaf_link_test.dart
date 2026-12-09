import 'package:flutter_test/flutter_test.dart';
import 'package:quran_quiz/data/models.dart';

void main() {
  test('رابط الآية يفتح مصحف تطبيق سورة على السورة والآية', () {
    expect(surahAppAyahUrl(18, 10).toString(), 'https://web.surahapp.com/ar/quran/?surah=18&aya=10');
  });
}
