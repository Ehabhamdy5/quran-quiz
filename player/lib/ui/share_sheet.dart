
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'brand.dart';

/// قائمة مشاركة تعمل على كل الأجهزة: تطبيقات معروفة بروابطها، ونسخ النص، ونافذة مشاركة الجهاز إن وُجدت.
///
/// كل خيار يُنفَّذ مباشرة عند الضغط عليه، لأن المتصفحات لا تفتح نوافذ المشاركة والتطبيقات
/// إلا استجابةً فورية لضغطة اللاعب.
Future<void> showShareSheet(
  BuildContext context, {
  required String title,
  required String text,
  Future<Uint8List?> Function()? image,
}) async {
  // تُجهَّز الصورة قبل أن يختار اللاعب، فلا يتأخر تنفيذ اختياره.
  final png = image == null ? null : await image();
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: BrandColors.card,
    builder: (context) => _ShareSheet(title: title, text: text, png: png),
  );
}

class _ShareSheet extends StatelessWidget {
  const _ShareSheet({required this.title, required this.text, this.png});
  final String title;
  final String text;
  final Uint8List? png;

  void _open(BuildContext context, String url) {
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication, webOnlyWindowName: '_blank');
    Navigator.of(context).pop();
  }

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(const SnackBar(content: Text('نُسخ النص والرابط، الصقه حيث تريد')));
    await Clipboard.setData(ClipboardData(text: text));
  }

  Future<void> _system(BuildContext context, {bool withImage = false}) async {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          text: text,
          files: withImage && png != null ? [XFile.fromData(png!, mimeType: 'image/png', name: 'quran-quiz-result.png')] : null,
          fileNameOverrides: withImage && png != null ? ['quran-quiz-result.png'] : null,
        ),
      );
      if (result.status == ShareResultStatus.unavailable) throw StateError('unavailable');
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      messenger.showSnackBar(const SnackBar(content: Text('لا يدعم هذا المتصفح المشاركة المباشرة، فنُسخ النص والرابط')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Uri.encodeComponent(text);
    final options = <(IconData, String, Color, VoidCallback)>[
      (Icons.chat, 'واتساب', const Color(0xFF1E8E4E), () => _open(context, 'https://wa.me/?text=$t')),
      (Icons.send, 'تيليجرام', const Color(0xFF2A8BC0), () => _open(context, 'https://t.me/share/url?url=&text=$t')),
      (Icons.alternate_email, 'إكس', const Color(0xFF222222), () => _open(context, 'https://x.com/intent/post?text=$t')),
      (Icons.copy, 'نسخ', BrandColors.olive, () => _copy(context)),
      (Icons.ios_share, 'تطبيقات أخرى', BrandColors.gold, () => _system(context)),
      if (png != null) (Icons.image_outlined, 'صورة النتيجة', BrandColors.oliveDark, () => _system(context, withImage: true)),
    ];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 18,
              runSpacing: 14,
              children: [
                for (final (icon, label, color, onTap) in options)
                  Semantics(
                    button: true,
                    label: label,
                    excludeSemantics: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: onTap,
                      child: SizedBox(
                        width: 76,
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: color,
                              child: Icon(icon, color: Colors.white),
                            ),
                            const SizedBox(height: 6),
                            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
