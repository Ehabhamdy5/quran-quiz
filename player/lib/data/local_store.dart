import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ما يُحفظ على جهاز اللاعب فقط: أفضل نتيجة وآخر نتيجة، وهل رأى شرح اللعب.
class LocalStore {
  LocalStore._(this._prefs);
  final SharedPreferences _prefs;

  static LocalStore? _instance;

  /// يزيد عند كل تغيير، لتحدّث الشاشات المفتوحة نفسها (مثل الرئيسية بعد جولة).
  static final changes = ValueNotifier<int>(0);

  static Future<LocalStore> open() async => _instance ??= LocalStore._(await SharedPreferences.getInstance());

  /// للاختبارات: يبدأ من مخزن فارغ.
  static void resetForTests() => _instance = null;

  static String _bestKey(int? category) => 'best_${category ?? 'all'}';

  int? best(int? category) => _prefs.getInt(_bestKey(category));
  int? get lastScore => _prefs.getInt('last_score');
  int? get bestOverall => _prefs.getInt('best_overall');
  bool get seenHowTo => _prefs.getBool('seen_how_to') ?? false;

  Future<void> markHowToSeen() => _prefs.setBool('seen_how_to', true);

  String? appearance(String key) => _prefs.getString('look_$key');
  Future<void> setAppearance(String key, String value) => _prefs.setString('look_$key', value);

  bool get soundMuted => _prefs.getBool('sound_muted') ?? false;
  Future<void> setSoundMuted(bool value) => _prefs.setBool('sound_muted', value);

  /// بعد «احذف بياناتي»: يمسح نتائج اللاعب المحفوظة على الجهاز، ويبقي المظهر والصوت لأنهما إعدادات الجهاز.
  Future<void> clearPlayerData() async {
    for (final key in _prefs.getKeys().toList()) {
      if (key.startsWith('best_') || key == 'last_score' || key == 'seen_how_to') await _prefs.remove(key);
    }
    changes.value++;
  }

  /// يسجّل نتيجة جولة ويعيد أفضل نتيجة سابقة (قبل هذه الجولة) لنفس التصنيف.
  Future<int?> recordScore(int? category, int score) async {
    final previous = best(category);
    if (previous == null || score > previous) await _prefs.setInt(_bestKey(category), score);
    final overall = bestOverall;
    if (overall == null || score > overall) await _prefs.setInt('best_overall', score);
    await _prefs.setInt('last_score', score);
    // بعد أول جولة لا حاجة لشرح طريقة اللعب.
    await markHowToSeen();
    changes.value++;
    return previous;
  }
}
