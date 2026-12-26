import 'package:material_ui/material_ui.dart';

class ColorUtils {
  static const String defaultHex = '#1D5FD8';

  /// Couleurs proposées pour une surprise. Toutes laissent un texte blanc
  /// lisible (contraste d'au moins 4,5:1).
  static const List<String> palette = [
    '#1D5FD8',
    '#CF3A12',
    '#007A7F',
    '#7A2BA8',
    '#C2185B',
    '#1F7A35',
    '#26242E',
  ];

  /// Convertit un hex (#RRGGBB) en Color.
  static Color fromHex(String hex) {
    final clean = hex.replaceFirst('#', '');
    final value = int.tryParse(clean, radix: 16);
    if (value == null) return fromHex(defaultHex);
    return Color(0xFF000000 | value);
  }

  /// Rapport de contraste WCAG entre deux couleurs opaques.
  static double contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final hi = la > lb ? la : lb;
    final lo = la > lb ? lb : la;
    return (hi + 0.05) / (lo + 0.05);
  }
}

/// Teintes dérivées de la couleur d'une surprise.
///
/// Les surprises créées avant la palette actuelle gardent leur couleur, parfois
/// claire : [on] et [text] garantissent que les textes restent lisibles.
class SurpriseColors {
  static const _ink = Color(0xFF14131A);
  static const _white = Color(0xFFFFFFFF);

  final Color base;

  const SurpriseColors(this.base);

  factory SurpriseColors.fromHex(String hex) =>
      SurpriseColors(ColorUtils.fromHex(hex));

  /// Fond des cartes verrouillées, cases vides, segments éteints.
  Color get dark => Color.lerp(base, Colors.black, 0.34)!;

  /// Touches de clavier, encart du code de partage.
  Color get light => Color.lerp(base, _white, 0.88)!;

  /// Texte posé sur [base].
  Color get on => _readableOn(base);

  /// Texte posé sur [dark].
  Color get onDark => _readableOn(dark);

  /// Version de [base] lisible sur fond blanc.
  Color get text {
    var c = base;
    while (ColorUtils.contrast(c, _white) < 4.5) {
      c = Color.lerp(c, Colors.black, 0.1)!;
    }
    return c;
  }

  static Color _readableOn(Color bg) =>
      ColorUtils.contrast(bg, _white) >= 3.5 ? _white : _ink;
}
