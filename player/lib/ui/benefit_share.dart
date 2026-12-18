import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'brand.dart';
import 'extras.dart';
import 'round_chrome.dart';

/// نص الفائدة كاملًا مع مصدرها، كما يُنسخ أو يُشارك.
String benefitShareText(String benefit, String source) =>
    '$benefit\n\nالمصدر: $source\n\nمن «اختبر معلوماتك القرآنية»، مركز تفسير\n$shareUrl';

/// زرّا نسخ الفائدة ومشاركتها، تحت بطاقة الفائدة وفي دفتر الفوائد.
///
/// المشاركة تصدّر الفائدة صورةً جاهزة للنشر مع النص، عبر نافذة المشاركة في الجهاز (share_plus)؛
/// وإن لم يدعم المتصفح المشاركة نُسخ النص بدلًا منها.
class BenefitShareButtons extends StatefulWidget {
  const BenefitShareButtons({super.key, required this.benefit, required this.source});
  final String benefit;
  final String source;

  @override
  State<BenefitShareButtons> createState() => _BenefitShareButtonsState();
}

class _BenefitShareButtonsState extends State<BenefitShareButtons> {
  final _cardKey = GlobalKey();
  bool _busy = false;

  String get _text => benefitShareText(widget.benefit, widget.source);

  Future<void> _copy({String message = 'نُسخت الفائدة ومصدرها'}) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: _text));
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  /// صورة الفائدة: تُرسم خارج الشاشة لحظة المشاركة ثم تُلتقط.
  Future<Uint8List?> _image() async {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return null;
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: 0,
        top: 0,
        child: Transform.translate(
          offset: const Offset(-6000, 0),
          child: RepaintBoundary(
            key: _cardKey,
            child: BenefitImageCard(benefit: widget.benefit, source: widget.source),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 60));
      final png = await captureBoundary(_cardKey, pixelRatio: 3);
      return png == null ? null : Uint8List.fromList(png);
    } catch (_) {
      return null;
    } finally {
      entry.remove();
    }
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final png = await _image();
      final params = ShareParams(
        text: _text,
        files: png == null ? null : [XFile.fromData(png, mimeType: 'image/png', name: 'faida.png')],
        fileNameOverrides: png == null ? null : ['faida.png'],
      );
      ShareResult result;
      try {
        result = await SharePlus.instance.share(params);
      } catch (_) {
        // بعض المتصفحات تشارك النص ولا تشارك الصور: نعيد المحاولة بالنص وحده.
        result = await SharePlus.instance.share(ShareParams(text: _text));
      }
      if (result.status == ShareResultStatus.unavailable) throw StateError('unavailable');
    } catch (_) {
      if (mounted) await _copy(message: 'لا يدعم هذا المتصفح المشاركة المباشرة، فنُسخت الفائدة ومصدرها');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      textStyle: TextStyle(fontFamily: brandFontFamily, fontSize: 14.5, fontWeight: FontWeight.w700),
    );
    return Wrap(
      spacing: 4,
      children: [
        TextButton.icon(style: style, onPressed: _copy, icon: const Icon(Icons.copy_rounded, size: 19), label: const Text('نسخ')),
        TextButton.icon(
          style: style,
          onPressed: _busy ? null : _share,
          icon: _busy
              ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.ios_share, size: 19),
          label: const Text('مشاركة'),
        ),
      ],
    );
  }
}

/// بطاقة الفائدة للنشر: 360×450 منطقيًّا (نسبة 4:5 المناسبة للمنشورات)، تُلتقط ×3.
class BenefitImageCard extends StatelessWidget {
  const BenefitImageCard({super.key, required this.benefit, required this.source});
  final String benefit;
  final String source;

  @override
  Widget build(BuildContext context) {
    final ink = BrandColors.deepGreen;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: BrandColors.cream,
        child: Container(
          width: 360,
          height: 450,
          padding: const EdgeInsets.fromLTRB(26, 24, 26, 20),
          decoration: BoxDecoration(
            color: BrandColors.cream,
            border: Border.all(color: BrandColors.gold.withValues(alpha: 0.6), width: 1.5),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const BrandMark(size: 26),
                  const SizedBox(width: 8),
                  Text(
                    'فائدة قرآنية',
                    style: TextStyle(fontFamily: brandFontFamily, fontSize: 17, fontWeight: FontWeight.w800, color: BrandColors.gold),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              CustomPaint(size: const Size(140, 12), painter: _Divider(BrandColors.gold)),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: 306,
                      child: QuranText(
                        benefit,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontFamily: brandFontFamily, fontSize: 19, height: 1.8, fontWeight: FontWeight.w700, color: ink),
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: BrandColors.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: BrandColors.border),
                ),
                child: Text(
                  'المصدر: $source',
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: brandFontFamily, fontSize: 13.5, height: 1.5, color: BrandColors.muted),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'اختبر معلوماتك القرآنية · مركز تفسير',
                style: TextStyle(fontFamily: brandFontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: BrandColors.olive),
              ),
              Text(
                shareUrl.replaceFirst('https://', '').replaceFirst(RegExp(r'/$'), ''),
                style: TextStyle(fontFamily: brandFontFamily, fontSize: 12, color: BrandColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Divider extends CustomPainter {
  _Divider(this.gold);
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final line = Paint()
      ..color = gold.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, y), Offset(size.width / 2 - 10, y), line);
    canvas.drawLine(Offset(size.width / 2 + 10, y), Offset(size.width, y), line);
    drawFivePointStar(canvas, Offset(size.width / 2, y), 5, Paint()..color = gold);
  }

  @override
  bool shouldRepaint(_Divider old) => old.gold != gold;
}
