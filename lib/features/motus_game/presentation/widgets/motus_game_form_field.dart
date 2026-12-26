import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/text_formatters.dart';
import '../../../../core/widgets/app_layout.dart';

/// Champ de formulaire utilisé lors de la création d'un élément Motus.
/// Le créateur tape le mot à deviner ; il est stocké en majuscules dans content.
class MotusGameFormField extends StatefulWidget {
  final String? initialValue;
  final void Function(String value) onChanged;
  final String? errorText;

  const MotusGameFormField({
    super.key,
    this.initialValue,
    required this.onChanged,
    this.errorText,
  });

  @override
  State<MotusGameFormField> createState() => _MotusGameFormFieldState();
}

class _MotusGameFormFieldState extends State<MotusGameFormField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: context.l10n.motusWordLabel,
      helper: context.l10n.motusFormHint,
      error: widget.errorText,
      child: TextField(
        controller: _controller,
        textCapitalization: TextCapitalization.characters,
        autocorrect: false,
        enableSuggestions: false,
        inputFormatters: [
          RemoveAccentsFormatter(),
          FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z]')),
          UpperCaseTextFormatter(),
        ],
        style: AppTheme.section.copyWith(letterSpacing: 2),
        onChanged: widget.onChanged,
        decoration: InputDecoration(hintText: context.l10n.motusWordHint),
      ),
    );
  }
}
