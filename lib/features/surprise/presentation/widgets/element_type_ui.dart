import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../domain/entities/surprise_element.dart';

/// Icône et nom affichés pour chaque type d'élément.
extension ElementTypeUi on ElementType {
  IconData get icon => switch (this) {
    ElementType.text => Icons.chat_bubble_outline_rounded,
    ElementType.image => Icons.image_outlined,
    ElementType.date => Icons.calendar_today_outlined,
    ElementType.location => Icons.place_outlined,
    ElementType.wordGame => Icons.shuffle_rounded,
    ElementType.puzzle => Icons.grid_view_rounded,
    ElementType.motusGame => Icons.keyboard_outlined,
    ElementType.scratchGame => Icons.auto_awesome_outlined,
    ElementType.codeGame => Icons.lock_outline_rounded,
  };

  String label(BuildContext context) {
    final l = context.l10n;
    return switch (this) {
      ElementType.text => l.elementTypeText,
      ElementType.image => l.elementTypeImage,
      ElementType.date => l.elementTypeDate,
      ElementType.location => l.elementTypeLocation,
      ElementType.wordGame => l.elementTypeWordGame,
      ElementType.puzzle => l.elementTypePuzzle,
      ElementType.motusGame => l.elementTypeMotus,
      ElementType.scratchGame => l.elementTypeScratch,
      ElementType.codeGame => l.elementTypeCodeGame,
    };
  }
}

/// Un Gratte-moi contient soit un message, soit l'adresse d'une image.
bool isImageUrl(String content) =>
    content.startsWith('http://') || content.startsWith('https://');

extension SurpriseElementUi on SurpriseElement {
  /// Vrai si le contenu est l'adresse d'une image à afficher.
  bool get hasImageContent => switch (type) {
    ElementType.image || ElementType.puzzle => true,
    ElementType.scratchGame => isImageUrl(content),
    _ => false,
  };
}
