import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../../features/surprise/presentation/widgets/image_picker_field.dart';

/// Form field for creating a puzzle element.
/// The user picks an image; it is stored as a plain URL in content.
class PuzzleGameFormField extends StatelessWidget {
  final String? initialUrl;
  final ValueChanged<String?> onUploaded;
  final String? errorText;

  const PuzzleGameFormField({
    super.key,
    this.initialUrl,
    required this.onUploaded,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: context.l10n.elementTypeImage,
      helper: context.l10n.puzzleFormHint,
      error: errorText,
      child: ImagePickerField(initialUrl: initialUrl, onUploaded: onUploaded),
    );
  }
}
