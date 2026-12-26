import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:surprise_me/features/surprise/domain/entities/surprise.dart';
import 'package:surprise_me/features/surprise/domain/entities/surprise_element.dart';
import 'package:surprise_me/features/unlock/data/datasources/unlock_local_datasource.dart';
import 'package:surprise_me/features/unlock/data/repositories/unlock_repository_impl.dart';
import 'package:surprise_me/features/unlock/domain/usecases/is_unlocked_usecase.dart';
import 'package:surprise_me/features/unlock/domain/usecases/try_unlock_usecase.dart';
import 'package:surprise_me/features/unlock/presentation/providers/unlock_provider.dart';
import 'package:surprise_me/features/unlock/presentation/screens/unlock_screen.dart';

import '../../../helpers/pump_app.dart';

const _surprise = Surprise(
  id: 's1',
  emoji: '🎂',
  title: 'Les 30 ans de Zoé',
  subtitle: '',
  shareCode: 'ZOE300',
  color: '#CF3A12',
  elements: [
    SurpriseElement(
      id: 'e1',
      type: ElementType.location,
      unlockCode: 'lyon',
      label: 'Le lieu',
      content: 'Place Bellecour',
    ),
    SurpriseElement(
      id: 'e2',
      type: ElementType.motusGame,
      unlockCode: 'JEU',
      label: 'Le mot caché',
      content: 'TRAMWAY',
    ),
  ],
);

void main() {
  late UnlockProvider provider;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final repository = UnlockRepositoryImpl(UnlockLocalDatasource());
    provider = UnlockProvider(
      tryUnlock: TryUnlockUseCase(repository),
      isUnlocked: IsUnlockedUseCase(repository),
      repository: repository,
    );
  });

  Future<void> submit(WidgetTester tester, String code) async {
    await pumpScreen(
      tester,
      UnlockScreen(provider: provider, surprise: _surprise),
    );
    await tester.enterText(find.byType(TextField), code);
    await tester.tap(find.text('Révéler'));
    await tester.pumpAndSettle();
  }

  testWidgets('un mauvais code affiche une erreur et ne débloque rien', (
    tester,
  ) async {
    await submit(tester, 'FAUX');
    expect(find.text('Code invalide. Vérifiez et réessayez.'), findsOneWidget);
    expect(find.text('Place Bellecour'), findsNothing);
    expect(provider.isUnlocked('s1', 'FAUX'), isFalse);
  });

  testWidgets('un bon code découvre l\'élément', (tester) async {
    await submit(tester, 'LYON');
    expect(find.text("C'est révélé !"), findsOneWidget);
    expect(find.text('Place Bellecour'), findsOneWidget);
    expect(provider.isUnlocked('s1', 'lyon'), isTrue);
  });

  testWidgets('débloquer un jeu ne montre pas sa solution', (tester) async {
    await submit(tester, 'JEU');
    expect(find.text('Le mot caché'), findsOneWidget);
    expect(find.textContaining('TRAMWAY'), findsNothing);
  });
}
