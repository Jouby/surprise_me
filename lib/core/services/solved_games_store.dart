import 'package:shared_preferences/shared_preferences.dart';

import '../../features/surprise/domain/entities/surprise_element.dart';

/// Persiste localement les IDs des jeux déjà résolus, une liste par jeu.
class SolvedGamesStore {
  /// Les clés de Motus, Gratte-moi et Code secret sont antérieures à cette
  /// classe : ne pas les renommer, la progression des joueurs serait perdue.
  static const _keys = {
    ElementType.motusGame: 'solved_motus_element_ids',
    ElementType.scratchGame: 'scratched_element_ids',
    ElementType.codeGame: 'solved_code_element_ids',
    ElementType.wordGame: 'solved_word_element_ids',
    ElementType.puzzle: 'solved_puzzle_element_ids',
  };

  Future<bool> isSolved(ElementType type, String elementId) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_keys[type]!) ?? []).contains(elementId);
  }

  Future<void> markSolved(ElementType type, String elementId) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_keys[type]!) ?? [];
    if (ids.contains(elementId)) return;
    await prefs.setStringList(_keys[type]!, [...ids, elementId]);
  }

  Future<void> clearElements(List<String> elementIds) async {
    if (elementIds.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    for (final key in _keys.values) {
      final ids = prefs.getStringList(key);
      if (ids == null) continue;
      await prefs.setStringList(
        key,
        ids.where((id) => !elementIds.contains(id)).toList(),
      );
    }
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in _keys.values) {
      await prefs.remove(key);
    }
  }
}
