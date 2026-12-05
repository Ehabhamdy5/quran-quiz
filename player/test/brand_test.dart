import 'package:flutter_test/flutter_test.dart';
import 'package:quran_quiz/ui/brand.dart';

void main() {
  test('the app theme uses the Tafsir Center colours and font', () {
    final theme = buildBrandTheme();
    expect(theme.colorScheme.primary, BrandColors.olive);
    expect(theme.colorScheme.secondary, BrandColors.gold);
    expect(theme.scaffoldBackgroundColor, BrandColors.cream);
    expect(theme.textTheme.bodyLarge?.fontFamily, brandFontFamily);
  });
}
