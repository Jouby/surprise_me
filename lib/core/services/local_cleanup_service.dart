import '../../features/unlock/data/datasources/unlock_local_datasource.dart';
import 'solved_games_store.dart';

/// Nettoie toutes les données locales associées à une surprise supprimée.
///
/// À appeler juste avant ou après la suppression distante d'une surprise.
/// Reçoit les IDs des éléments pour purger les états de jeu persistés.
class LocalCleanupService {
  final _unlock = UnlockLocalDatasource();
  final _games = SolvedGamesStore();

  Future<void> cleanSurprise({
    required String surpriseId,
    required List<String> elementIds,
  }) async {
    await Future.wait([
      _unlock.clearCodes(surpriseId),
      _games.clearElements(elementIds),
    ]);
  }

  /// Supprime toutes les données locales (codes déverrouillés, jeux résolus).
  Future<void> clearAll() async {
    await Future.wait([_unlock.clearAll(), _games.clearAll()]);
  }
}
