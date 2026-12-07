import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'brand.dart';

/// الصور الجاهزة: رموز بألوان هادئة متناسقة مع الهوية، بلا صور أشخاص.
const avatarPresets = <String, (IconData, Color)>{
  'p1': (Icons.menu_book, Color(0xFF617335)),
  'p2': (Icons.mosque, Color(0xFF2F5D7C)),
  'p3': (Icons.star, Color(0xFFA58646)),
  'p4': (Icons.nightlight_round, Color(0xFF3F4B26)),
  'p5': (Icons.spa, Color(0xFF1F7A5A)),
  'p6': (Icons.wb_sunny, Color(0xFFB7791F)),
  'p7': (Icons.auto_awesome, Color(0xFF8A5A2B)),
  'p8': (Icons.park, Color(0xFF4E6B2E)),
  'p9': (Icons.water_drop, Color(0xFF2E6F8E)),
  'p10': (Icons.landscape, Color(0xFF6B5B3E)),
  'p11': (Icons.local_florist, Color(0xFF8E4A5A)),
  'p12': (Icons.lightbulb, Color(0xFF5E3C1C)),
};

/// صورة اللاعب: المرفوعة إن وُجدت، ثم الجاهزة، ثم الحرف الأول من الاسم.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({super.key, required this.name, this.avatar, this.photoUrl, this.size = 40, this.highlight = false});
  final String name;
  final String? avatar;
  final String? photoUrl;
  final double size;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final preset = avatarPresets[avatar];
    final initial = name.trim().isEmpty ? '؟' : name.trim().characters.first;
    final fallback = preset != null
        ? CircleAvatar(
            radius: size / 2,
            backgroundColor: preset.$2,
            child: Icon(preset.$1, color: Colors.white, size: size * 0.55),
          )
        : CircleAvatar(
            radius: size / 2,
            backgroundColor: highlight ? BrandColors.olive : BrandColors.correctTint,
            foregroundColor: highlight ? Colors.white : BrandColors.deepGreen,
            child: Text(
              initial,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: size * 0.42),
            ),
          );
    final url = photoUrl;
    if (url == null) return fallback;
    return ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: Image.network(url, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback),
      ),
    );
  }
}

/// يقص الصورة مربعًا من وسطها ويصغّرها إلى [size] بكسل، ويعيدها PNG.
/// التصغير على جهاز اللاعب يُبقي الملف صغيرًا (أقل من نصف ميجابايت) قبل الرفع.
Future<List<int>> squarePng(List<int> bytes, {int size = 256}) async {
  final codec = await ui.instantiateImageCodec(Uint8List.fromList(bytes));
  final frame = await codec.getNextFrame();
  final src = frame.image;
  final side = src.width < src.height ? src.width : src.height;
  final from = Rect.fromLTWH((src.width - side) / 2, (src.height - side) / 2, side.toDouble(), side.toDouble());
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
      .drawImageRect(src, from, Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()), Paint()..filterQuality = FilterQuality.high);
  final out = await recorder.endRecording().toImage(size, size);
  final data = await out.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}
