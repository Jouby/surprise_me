import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../surprise/presentation/widgets/element_type_ui.dart';
import '../../../surprise/presentation/widgets/image_picker_field.dart';

/// Champ de formulaire pour l'élément Gratte-moi.
/// Permet au créateur de choisir entre un message texte ou une image à révéler.
class ScratchGameFormField extends StatefulWidget {
  final String? initialValue;
  final void Function(String value) onChanged;
  final String? errorText;
  final SurpriseColors colors;

  const ScratchGameFormField({
    super.key,
    this.initialValue,
    required this.onChanged,
    required this.colors,
    this.errorText,
  });

  @override
  State<ScratchGameFormField> createState() => _ScratchGameFormFieldState();
}

class _ScratchGameFormFieldState extends State<ScratchGameFormField> {
  late bool _isImageMode;
  late final TextEditingController _textController;
  String? _imageUrl;

  @override
  void initState() {
    super.initState();
    final init = widget.initialValue ?? '';
    _isImageMode = isImageUrl(init);
    _textController = TextEditingController(text: _isImageMode ? '' : init);
    if (_isImageMode) _imageUrl = init;
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _switchMode(bool imageMode) {
    setState(() {
      _isImageMode = imageMode;
      _textController.clear();
      _imageUrl = null;
    });
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          spacing: 8,
          children: [
            _buildMode(
              context.l10n.scratchContentTypeText,
              Icons.chat_bubble_outline_rounded,
              imageMode: false,
            ),
            _buildMode(
              context.l10n.scratchContentTypeImage,
              Icons.image_outlined,
              imageMode: true,
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_isImageMode)
          LabeledField(
            label: context.l10n.elementTypeImage,
            helper: context.l10n.scratchImageFormHint,
            error: widget.errorText,
            child: ImagePickerField(
              initialUrl: _imageUrl,
              onUploaded: (url) {
                setState(() => _imageUrl = url);
                widget.onChanged(url ?? '');
              },
            ),
          )
        else
          LabeledField(
            label: context.l10n.scratchMessageLabel,
            helper: context.l10n.scratchFormHint,
            error: widget.errorText,
            child: TextField(
              controller: _textController,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              style: AppTheme.body,
              onChanged: widget.onChanged,
              decoration: InputDecoration(
                hintText: context.l10n.scratchMessageHint,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMode(String label, IconData icon, {required bool imageMode}) {
    final selected = _isImageMode == imageMode;
    return Expanded(
      child: Semantics(
        selected: selected,
        child: AppButton(
          label: label,
          icon: icon,
          background: selected ? widget.colors.base : AppTheme.grey,
          foreground: selected ? widget.colors.on : AppTheme.ink,
          onTap: () {
            if (!selected) _switchMode(imageMode);
          },
        ),
      ),
    );
  }
}
