import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Jetons de design de l'app.
///
/// Le principe : un fond neutre (blanc, gris, encre) et, dès qu'une surprise
/// est affichée, sa couleur en aplat avec son emoji en très grand. Les teintes
/// dérivées de la couleur d'une surprise sont dans `SurpriseColors`.
class AppTheme {
  static const String fontFamily = 'RethinkSans';

  static const Color ink = Color(0xFF14131A);
  static const Color white = Color(0xFFFFFFFF);
  static const Color grey = Color(0xFFEFEEF2);
  static const Color muted = Color(0xFF5B5866);
  static const Color border = Color(0xFF8D8A99);
  static const Color danger = Color(0xFFB3141D);

  /// Lettre ou chiffre présent mais mal placé dans les jeux.
  static const Color misplaced = Color(0xFFFFC53D);

  // ── Rayons ────────────────────────────────────────────────────────────────
  static const double radiusField = 16;
  static const double radiusButton = 18;
  static const double radiusCard = 20;
  static const double radiusBlock = 24;
  static const double radiusPanel = 32;

  // ── Textes ────────────────────────────────────────────────────────────────
  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 38,
    height: 1,
    fontWeight: FontWeight.w800,
    letterSpacing: -1,
    color: ink,
  );
  static const TextStyle title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    height: 1.1,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    color: ink,
  );
  static const TextStyle section = TextStyle(
    fontFamily: fontFamily,
    fontSize: 17,
    height: 1.25,
    fontWeight: FontWeight.w700,
    color: ink,
  );
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: ink,
  );
  static const TextStyle hint = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: muted,
  );

  /// Style des codes (partage, déverrouillage).
  static const TextStyle code = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    height: 1.2,
    fontWeight: FontWeight.w800,
    letterSpacing: 6,
    color: ink,
  );

  /// Icônes de la barre d'état lisibles sur [background].
  static SystemUiOverlayStyle overlayFor(Color background) =>
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark
      ? SystemUiOverlayStyle.light
      : SystemUiOverlayStyle.dark;

  static OutlineInputBorder _fieldBorder(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusField),
        borderSide: BorderSide(color: color, width: width),
      );

  static ThemeData get theme {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: ink,
            brightness: Brightness.light,
          ).copyWith(
            primary: ink,
            onPrimary: white,
            secondary: ink,
            onSecondary: white,
            surface: white,
            onSurface: ink,
            onSurfaceVariant: muted,
            surfaceContainerHigh: white,
            surfaceContainerHighest: grey,
            outline: border,
            error: danger,
            onError: white,
          ),
      scaffoldBackgroundColor: white,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
      dialogTheme: DialogThemeData(
        backgroundColor: white,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: title.copyWith(fontSize: 22),
        contentTextStyle: body.copyWith(color: muted),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusBlock),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ink,
          textStyle: section.copyWith(fontSize: 16),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ink,
        contentTextStyle: body.copyWith(color: white, fontSize: 15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusField),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: ink),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 15,
        ),
        border: _fieldBorder(border, 1.5),
        enabledBorder: _fieldBorder(border, 1.5),
        focusedBorder: _fieldBorder(ink, 2),
        errorBorder: _fieldBorder(danger, 1.5),
        focusedErrorBorder: _fieldBorder(danger, 2),
        hintStyle: body.copyWith(color: muted, letterSpacing: 0),
        errorStyle: hint.copyWith(color: danger, fontSize: 13),
        errorMaxLines: 3,
      ),
    );
  }
}
