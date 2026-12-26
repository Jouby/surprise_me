import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:surprise_me/features/code_game/presentation/screens/code_game_screen.dart';
import 'package:surprise_me/features/motus_game/presentation/screens/motus_game_screen.dart';
import 'package:surprise_me/features/scratch_game/presentation/screens/scratch_game_screen.dart';
import 'package:surprise_me/features/word_game/presentation/screens/word_game_screen.dart';

import '../../helpers/pump_app.dart';

const _blue = Color(0xFF1D5FD8);

void main() {
  Future<void> typeKeys(WidgetTester tester, String keys) async {
    for (final key in keys.split('')) {
      // La touche du clavier est dessinée après la grille.
      await tester.tap(find.text(key).last);
      await tester.pump();
    }
  }

  testWidgets('Motus : la victoire est gardée même avec le bouton retour', (
    tester,
  ) async {
    final results = await pumpScreen(
      tester,
      const MotusGameScreen(word: 'BAL', themeColor: _blue),
    );
    await typeKeys(tester, 'AL');
    await tester.tap(find.text('Valider'));
    await tester.pumpAndSettle();
    expect(find.text('Bravo ! Tu as trouvé le mot !'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    expect(results, [true]);
  });

  testWidgets('Motus : quitter sans avoir trouvé ne résout rien', (
    tester,
  ) async {
    final results = await pumpScreen(
      tester,
      const MotusGameScreen(word: 'BAL', themeColor: _blue),
    );
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    expect(results, [null]);
  });

  testWidgets('Code secret : perdu après 8 essais, puis rejouer', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const CodeGameScreen(code: '1206', themeColor: _blue),
    );
    for (var i = 0; i < 8; i++) {
      await typeKeys(tester, '3333');
      await tester.tap(find.text('OK'));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.textContaining('1206'), findsOneWidget);
    await tester.tap(find.text('Rejouer'));
    await tester.pumpAndSettle();
    expect(find.text('8 tentatives restantes'), findsOneWidget);
  });

  testWidgets('Mot mêlé : toucher les lettres dans l\'ordre résout le mot', (
    tester,
  ) async {
    final results = await pumpScreen(
      tester,
      const WordGameScreen(word: 'VALISE', themeColor: _blue),
    );
    await typeKeys(tester, 'VALISE');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voir la surprise'));
    await tester.pumpAndSettle();
    expect(results, [true]);
  });

  testWidgets('Gratte-moi : tout gratter révèle le message', (tester) async {
    await pumpScreen(
      tester,
      const ScratchGameScreen(
        content: 'Rendez-vous samedi',
        emoji: '🎁',
        themeColor: _blue,
      ),
    );
    for (var y = 130.0; y < 610; y += 45) {
      await tester.dragFrom(Offset(20, y), const Offset(350, 0));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Message révélé !'), findsOneWidget);
    expect(find.text('Voir la surprise'), findsOneWidget);
  });
}
