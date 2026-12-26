import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/error_utils.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../domain/entities/element_draft.dart';
import '../../domain/entities/surprise.dart';
import '../../domain/usecases/update_surprise_usecase.dart';
import '../providers/surprise_provider.dart';
import '../widgets/surprise_editor.dart';

class EditSurpriseScreen extends StatefulWidget {
  final Surprise surprise;

  const EditSurpriseScreen({super.key, required this.surprise});

  @override
  State<EditSurpriseScreen> createState() => _EditSurpriseScreenState();
}

class _EditSurpriseScreenState extends State<EditSurpriseScreen> {
  late final SurpriseDraft _draft;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final surprise = widget.surprise;
    _draft = SurpriseDraft(
      emoji: surprise.emoji,
      color: surprise.color,
      title: surprise.title,
      subtitle: surprise.subtitle,
      elements: surprise.elements.map(ElementDraft.fromElement).toList(),
    );
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await context.read<SurpriseProvider>().update(
        UpdateSurpriseParams(
          surpriseId: widget.surprise.id,
          emoji: _draft.emoji,
          title: _draft.title.text.trim(),
          subtitle: _draft.subtitle.text.trim(),
          color: _draft.color,
          originalElements: widget.surprise.elements,
          updatedElements: _draft.elements,
        ),
      );
      if (!mounted) return;
      setState(() => _saving = false);
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppMessage(context, errorMessage(e, context));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SurpriseEditor(
      draft: _draft,
      saving: _saving,
      saveLabel: context.l10n.save,
      onSave: _save,
      markNewElements: true,
    );
  }
}
