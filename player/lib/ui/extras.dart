import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../data/local_store.dart';
import 'brand.dart';

/// خط الآيات: نسخي، أكبر قليلًا من النص المحيط.
const quranFontFamily = 'Amiri';

/// نص فيه آيات بين ﴿ ﴾: تُعرض الآيات بالخط النسخي وبقية النص بخط الواجهة.
class QuranText extends StatelessWidget {
  const QuranText(this.text, {super.key, this.style, this.textAlign});
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    final spans = <TextSpan>[];
    final pattern = RegExp(r'﴿[^﴾]*﴾');
    var last = 0;
    for (final m in pattern.allMatches(text)) {
      if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
      spans.add(
        TextSpan(
          text: m.group(0),
          style: TextStyle(fontFamily: quranFontFamily, fontSize: (base.fontSize ?? 16) * 1.15, height: 1.6, color: BrandColors.oliveDark),
        ),
      );
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return Text.rich(
      TextSpan(style: base, children: spans),
      textAlign: textAlign,
    );
  }
}

/// المؤثرات الصوتية، مع كتم يُحفظ على الجهاز.
abstract final class Sfx {
  /// يُعطَّل في الاختبارات.
  static bool enabled = true;
  static bool _muted = false;
  static bool _loaded = false;
  static final _players = <String, AudioPlayer>{};

  static bool get muted => _muted;

  static Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      _muted = (await LocalStore.open()).soundMuted;
    } catch (_) {}
  }

  static Future<void> setMuted(bool value) async {
    _muted = value;
    try {
      await (await LocalStore.open()).setSoundMuted(value);
    } catch (_) {}
  }

  static void correct() => _play('correct');
  static void wrong() => _play('wrong');
  static void tick() => _play('tick');
  static void finish() => _play('finish');

  static void _play(String name) {
    if (!enabled || _muted) return;
    try {
      final player = _players.putIfAbsent(name, () => AudioPlayer()..setReleaseMode(ReleaseMode.stop));
      unawaited(player.play(AssetSource('sounds/$name.wav'), volume: 0.6).catchError((_) {}));
    } catch (_) {
      // الصوت تحسين، لا يوقف اللعب إن تعذّر.
    }
  }
}

/// زر كتم الصوت وتشغيله.
class SoundToggle extends StatefulWidget {
  const SoundToggle({super.key});

  @override
  State<SoundToggle> createState() => _SoundToggleState();
}

class _SoundToggleState extends State<SoundToggle> {
  @override
  void initState() {
    super.initState();
    Sfx.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: Sfx.muted ? 'تشغيل الصوت' : 'كتم الصوت',
    icon: Icon(Sfx.muted ? Icons.volume_off : Icons.volume_up),
    onPressed: () async {
      await Sfx.setMuted(!Sfx.muted);
      if (mounted) setState(() {});
    },
  );
}

/// خلفية بزخرفة هندسية خفيفة جدًّا (نجوم ثمانية) خلف المحتوى.
class PatternBackground extends StatelessWidget {
  const PatternBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: const _PatternPainter(), child: child);
}

class _PatternPainter extends CustomPainter {
  const _PatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 56.0;
    final paint = Paint()
      ..color = BrandColors.olive.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var y = 0.0; y < size.height + cell; y += cell) {
      for (var x = 0.0; x < size.width + cell; x += cell) {
        final c = Offset(x + ((y / cell).round().isOdd ? cell / 2 : 0), y);
        for (final a in const [0.0, math.pi / 4]) {
          canvas.save();
          canvas.translate(c.dx, c.dy);
          canvas.rotate(a);
          canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: 18, height: 18), paint);
          canvas.restore();
        }
      }
    }
  }

  @override
  bool shouldRepaint(_PatternPainter old) => false;
}

/// يحوّل ما داخل [RepaintBoundary] إلى صورة PNG.
Future<List<int>?> captureBoundary(GlobalKey key, {double pixelRatio = 3}) async {
  final boundary = key.currentContext?.findRenderObject();
  if (boundary is! RenderRepaintBoundary) return null;
  final image = await boundary.toImage(pixelRatio: pixelRatio);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data?.buffer.asUint8List();
}

/// أيقونة كل شارة.
IconData badgeIcon(String id) => switch (id) {
  'first_round' => Icons.flag,
  'perfect_round' => Icons.workspace_premium,
  'daily_player' => Icons.wb_sunny,
  'challenger' => Icons.sports_kabaddi,
  'streak_3' || 'streak_7' || 'streak_30' => Icons.local_fire_department,
  'rounds_10' || 'rounds_50' => Icons.military_tech,
  _ when id.startsWith('master_') => Icons.verified,
  _ => Icons.star,
};
