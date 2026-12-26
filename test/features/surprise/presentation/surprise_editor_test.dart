import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:surprise_me/features/surprise/domain/entities/element_draft.dart';
import 'package:surprise_me/features/surprise/domain/entities/surprise_element.dart';
import 'package:surprise_me/features/surprise/presentation/widgets/surprise_editor.dart';

import '../../../helpers/pump_app.dart';

void main() {
  late SurpriseDraft draft;
  late int saves;

  setUp(() {
    saves = 0;
    draft = SurpriseDraft(
      color: '#F57F17',
      elements: [
        const ElementDraft(
          id: 'e1',
          type: ElementType.text,
          label: 'Un indice',
          content: 'Bonjour',
          unlockCode: 'A1',
        ),
      ],
    );
  });
  tearDown(() => draft.dispose());

  Future<void> pumpEditor(WidgetTester tester) => pumpScreen(
    tester,
    SurpriseEditor(
      draft: draft,
      saving: false,
      saveLabel: 'Enregistrer',
      onSave: () => saves++,
    ),
  );

  testWidgets('demande un titre avant d\'enregistrer', (tester) async {
    await pumpEditor(tester);
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.text('Le titre est requis.'), findsOneWidget);
    expect(saves, 0);

    await tester.enterText(find.byType(TextField).first, 'Voyage');
    await tester.pumpAndSettle();
    expect(find.text('Le titre est requis.'), findsNothing);
    await tester.tap(find.text('Enregistrer'));
    expect(saves, 1);
  });

  testWidgets('garde une ancienne couleur et permet d\'en changer', (
    tester,
  ) async {
    await pumpEditor(tester);
    expect(find.bySemanticsLabel('Couleur actuelle'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Sarcelle'));
    await tester.pumpAndSettle();
    expect(draft.color, '#007A7F');
    // L'ancienne reste proposée tant que l'écran est ouvert.
    expect(find.bySemanticsLabel('Couleur actuelle'), findsOneWidget);
  });

  testWidgets('duplique et retire un élément', (tester) async {
    await pumpEditor(tester);
    await tester.tap(find.byTooltip('Dupliquer'));
    await tester.pumpAndSettle();
    expect(draft.elements, hasLength(2));
    expect(draft.elements.last.isNew, isTrue);
    expect(find.text('2 éléments'), findsOneWidget);
    await tester.tap(find.byTooltip('Supprimer').first);
    await tester.pumpAndSettle();
    expect(draft.elements, hasLength(1));
  });
}
