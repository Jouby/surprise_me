import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:surprise_me/core/services/solved_games_store.dart';
import 'package:surprise_me/features/surprise/domain/entities/surprise_element.dart';

void main() {
  test(
    'relit la progression enregistrée par les versions précédentes',
    () async {
      SharedPreferences.setMockInitialValues({
        'solved_motus_element_ids': ['m1'],
        'scratched_element_ids': ['s1'],
        'solved_code_element_ids': ['c1'],
      });
      final store = SolvedGamesStore();
      expect(await store.isSolved(ElementType.motusGame, 'm1'), isTrue);
      expect(await store.isSolved(ElementType.scratchGame, 's1'), isTrue);
      expect(await store.isSolved(ElementType.codeGame, 'c1'), isTrue);
      expect(await store.isSolved(ElementType.codeGame, 'm1'), isFalse);
    },
  );

  test('marque puis efface les jeux de la surprise supprimée', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SolvedGamesStore();
    await store.markSolved(ElementType.wordGame, 'a');
    await store.markSolved(ElementType.puzzle, 'b');
    await store.markSolved(ElementType.puzzle, 'autre');
    await store.clearElements(['a', 'b']);
    expect(await store.isSolved(ElementType.wordGame, 'a'), isFalse);
    expect(await store.isSolved(ElementType.puzzle, 'b'), isFalse);
    expect(await store.isSolved(ElementType.puzzle, 'autre'), isTrue);
  });
}
