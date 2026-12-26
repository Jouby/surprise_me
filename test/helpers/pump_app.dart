import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:surprise_me/core/theme/app_theme.dart';
import 'package:surprise_me/l10n/app_localizations.dart';

/// Affiche [screen] par-dessus une page d'accueil, sur un écran de téléphone,
/// et retourne la valeur renvoyée quand il se ferme.
Future<List<Object?>> pumpScreen(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final results = <Object?>[];
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      theme: AppTheme.theme,
      locale: const Locale('fr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const SizedBox.shrink(),
    ),
  );
  navigator.currentState!
      .push<Object?>(MaterialPageRoute(builder: (_) => screen))
      .then(results.add);
  await tester.pumpAndSettle();
  return results;
}
