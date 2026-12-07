import 'package:material_ui/material_ui.dart';

import '../data/local_store.dart';

/// لوحة ألوان كاملة للواجهة.
class Palette {
  const Palette({
    required this.id,
    required this.name,
    required this.primary,
    required this.primaryDark,
    required this.text,
    required this.muted,
    required this.background,
    required this.paper,
    required this.card,
    required this.border,
    required this.gold,
    required this.goldBright,
    required this.tint,
    required this.goldTint,
    required this.wrongTint,
  });
  final String id;
  final String name;
  final Color primary;
  final Color primaryDark;
  final Color text;
  final Color muted;
  final Color background;
  final Color paper;
  final Color card;
  final Color border;
  final Color gold;
  final Color goldBright;
  final Color tint;
  final Color goldTint;
  final Color wrongTint;

  /// النسخة الداكنة من اللوحة: خلفيات داكنة ونصوص فاتحة، واللون الأساسي أفتح قليلًا ليُقرأ عليها.
  Palette dark() {
    const card = Color(0xFF24282B);
    final lighter = Color.lerp(primary, Colors.white, 0.18)!;
    return Palette(
      id: id,
      name: name,
      primary: lighter,
      primaryDark: primaryDark,
      text: const Color(0xFFECE8DD),
      muted: const Color(0xFFB6B3A8),
      background: const Color(0xFF16181A),
      paper: const Color(0xFF1E2123),
      card: card,
      border: const Color(0xFF3A4044),
      gold: const Color(0xFFD4A94A),
      goldBright: const Color(0xFFE0B65A),
      tint: Color.alphaBlend(lighter.withValues(alpha: 0.28), card),
      goldTint: Color.alphaBlend(const Color(0xFFD4A94A).withValues(alpha: 0.22), card),
      wrongTint: Color.alphaBlend(const Color(0xFFC0392B).withValues(alpha: 0.28), card),
    );
  }
}

const palettes = <Palette>[
  Palette(
    id: 'olive',
    name: 'زيتوني (هوية المركز)',
    primary: Color(0xFF617335),
    primaryDark: Color(0xFF3F4B26),
    text: Color(0xFF4A5624),
    muted: Color(0xFF5A5C50),
    background: Color(0xFFF7F1E5),
    paper: Color(0xFFFAF6EB),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFD9D6C6),
    gold: Color(0xFFA58646),
    goldBright: Color(0xFFD4A94A),
    tint: Color(0xFFE6EBD6),
    goldTint: Color(0xFFF6EBD2),
    wrongTint: Color(0xFFF8E3E0),
  ),
  Palette(
    id: 'navy',
    name: 'أزرق ليلي',
    primary: Color(0xFF2F5D7C),
    primaryDark: Color(0xFF1F3F55),
    text: Color(0xFF1E3445),
    muted: Color(0xFF4F5B63),
    background: Color(0xFFF1F4F6),
    paper: Color(0xFFF7F9FA),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFCBD5DC),
    gold: Color(0xFF9C7632),
    goldBright: Color(0xFFD9A94A),
    tint: Color(0xFFDCE8EF),
    goldTint: Color(0xFFF5ECD8),
    wrongTint: Color(0xFFF8E3E0),
  ),
  Palette(
    id: 'sand',
    name: 'رملي',
    primary: Color(0xFF8A5A2B),
    primaryDark: Color(0xFF5E3C1C),
    text: Color(0xFF4A3420),
    muted: Color(0xFF66594C),
    background: Color(0xFFF6EEE3),
    paper: Color(0xFFFBF6EF),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFDCCBB5),
    gold: Color(0xFF946A28),
    goldBright: Color(0xFFD4A04A),
    tint: Color(0xFFEFE2CF),
    goldTint: Color(0xFFF6EAD2),
    wrongTint: Color(0xFFF8E3E0),
  ),
  Palette(
    id: 'emerald',
    name: 'زمردي',
    primary: Color(0xFF1F7A5A),
    primaryDark: Color(0xFF145440),
    text: Color(0xFF1C3F33),
    muted: Color(0xFF4C5F57),
    background: Color(0xFFEEF5F1),
    paper: Color(0xFFF6FAF8),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFC6DBD1),
    gold: Color(0xFF9C7632),
    goldBright: Color(0xFFD4A94A),
    tint: Color(0xFFD6EBE2),
    goldTint: Color(0xFFF5ECD8),
    wrongTint: Color(0xFFF8E3E0),
  ),
];

/// خطوط الواجهة المتاحة للاعب.
const fontChoices = <String, String>{'Tajawal': 'تجوّل', 'Cairo': 'القاهرة', 'Amiri': 'أميري (نسخي)'};

/// أحجام الخط: الاسم ومعامل التكبير.
const textSizeChoices = <String, (String, double)>{'small': ('صغير', 0.9), 'medium': ('متوسط', 1.0), 'large': ('كبير', 1.15)};

/// إعدادات المظهر على جهاز اللاعب.
class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final instance = AppSettings._();

  String _paletteId = 'olive';
  bool _dark = false;
  String _font = 'Tajawal';
  String _textSize = 'medium';
  Palette _resolved = palettes.first;

  String get paletteId => _paletteId;
  bool get dark => _dark;
  String get fontFamily => _font;
  String get textSize => _textSize;
  double get textScale => textSizeChoices[_textSize]?.$2 ?? 1.0;

  /// اللوحة الفعلية بعد تطبيق الوضع الليلي.
  Palette get palette => _resolved;

  void _resolve() {
    final base = palettes.firstWhere((p) => p.id == _paletteId, orElse: () => palettes.first);
    _resolved = _dark ? base.dark() : base;
  }

  /// يُقرأ مرة عند التشغيل.
  Future<void> load() async {
    try {
      final s = await LocalStore.open();
      _paletteId = s.appearance('palette') ?? _paletteId;
      _dark = s.appearance('dark') == 'true';
      final font = s.appearance('font');
      if (font != null && fontChoices.containsKey(font)) _font = font;
      final size = s.appearance('text_size');
      if (size != null && textSizeChoices.containsKey(size)) _textSize = size;
    } catch (_) {
      // بلا تخزين محلي نكتفي بالمظهر الافتراضي.
    }
    _resolve();
  }

  Future<void> _save(String key, String value) async {
    try {
      await (await LocalStore.open()).setAppearance(key, value);
    } catch (_) {}
  }

  void setPalette(String id) {
    _paletteId = id;
    _resolve();
    notifyListeners();
    _save('palette', id);
  }

  void setDark(bool value) {
    _dark = value;
    _resolve();
    notifyListeners();
    _save('dark', '$value');
  }

  void setFont(String family) {
    _font = family;
    notifyListeners();
    _save('font', family);
  }

  void setTextSize(String size) {
    _textSize = size;
    notifyListeners();
    _save('text_size', size);
  }

  /// للاختبارات: يعيد المظهر الافتراضي.
  @visibleForTesting
  void reset() {
    _paletteId = 'olive';
    _dark = false;
    _font = 'Tajawal';
    _textSize = 'medium';
    _resolve();
  }
}
