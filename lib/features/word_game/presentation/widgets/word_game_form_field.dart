import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/text_formatters.dart';
import '../../../../core/widgets/app_layout.dart';

/// Form field used when creating a word-game element.
/// The creator types the word to guess; it is stored as plain uppercase text.
class WordGameFormField extends StatefulWidget {
  final String? initialValue;
  final void Function(String value) onChanged;
  final String? errorText;

  const WordGameFormField({
    super.key,
    this.initialValue,
    required this.onChanged,
    this.errorText,
  });

  @override
  State<WordGameFormField> createState() => _WordGameFormFieldState();
}

class _WordGameFormFieldState extends State<WordGameFormField> {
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
      label: context.l10n.wordToGuessLabel,
      helper: context.l10n.wordGameHint,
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
        decoration: InputDecoration(hintText: context.l10n.wordToGuessHint),
      ),
    );
  }
}
