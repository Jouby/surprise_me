import 'package:flutter_test/flutter_test.dart';
import 'package:surprise_me/core/theme/app_theme.dart';
import 'package:surprise_me/core/utils/color_utils.dart';

void main() {
  // Couleurs de l'ancienne palette, encore portées par des surprises en base.
  const legacy = ['#2E6DA4', '#1A3A5C', '#880E4F', '#E64A19', '#F57F17'];

  test('le blanc est lisible sur toutes les couleurs proposées', () {
    for (final hex in ColorUtils.palette) {
      final color = ColorUtils.fromHex(hex);
      expect(
        ColorUtils.contrast(color, AppTheme.white),
        greaterThanOrEqualTo(4.5),
        reason: hex,
      );
      expect(SurpriseColors(color).on, AppTheme.white, reason: hex);
    }
  });

  test('les textes restent lisibles sur les anciennes couleurs', () {
    for (final hex in [...legacy, '#FFFFFF', '#FFEB3B']) {
      final colors = SurpriseColors.fromHex(hex);
      expect(
        ColorUtils.contrast(colors.on, colors.base),
        greaterThanOrEqualTo(3.5),
        reason: hex,
      );
      expect(
        ColorUtils.contrast(colors.text, AppTheme.white),
        greaterThanOrEqualTo(4.5),
        reason: hex,
      );
    }
  });

  test('une couleur illisible retombe sur la couleur par défaut', () {
    expect(ColorUtils.fromHex('oops'), ColorUtils.fromHex('#1D5FD8'));
  });
}
