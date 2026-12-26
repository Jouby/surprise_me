import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/utils/error_utils.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../../core/widgets/emoji_art.dart';
import '../providers/surprise_provider.dart';
import '../widgets/share_sheet.dart';
import '../widgets/surprise_editor.dart';

class CreateSurpriseScreen extends StatefulWidget {
  const CreateSurpriseScreen({super.key});

  @override
  State<CreateSurpriseScreen> createState() => _CreateSurpriseScreenState();
}

class _CreateSurpriseScreenState extends State<CreateSurpriseScreen> {
  final _draft = SurpriseDraft();
  bool _saving = false;
  String? _createdCode;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final code = await context.read<SurpriseProvider>().create(
        emoji: _draft.emoji,
        title: _draft.title.text.trim(),
        subtitle: _draft.subtitle.text.trim(),
        color: _draft.color,
        elements: _draft.elements.map((e) => e.toMap()).toList(),
      );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _createdCode = code;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppMessage(context, errorMessage(e, context));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_createdCode != null) {
      return SurpriseCreatedView(
        emoji: _draft.emoji,
        colors: SurpriseColors.fromHex(_draft.color),
        shareCode: _createdCode!,
        onDone: _openCreated,
      );
    }
    return SurpriseEditor(
      draft: _draft,
      saving: _saving,
      saveLabel: context.l10n.createButton,
      onSave: _save,
    );
  }

  /// Ouvre la surprise créée, ou l'accueil si la liste n'a pas pu être
  /// rechargée après la création.
  void _openCreated() {
    final created = context
        .read<SurpriseProvider>()
        .createdSurprises
        .where((s) => s.shareCode == _createdCode)
        .firstOrNull;
    if (created == null) {
      context.pop();
      return;
    }
    context.pushReplacement(
      '/surprise/${created.id}',
      extra: SurpriseRouteArgs(surprise: created, isOwner: true),
    );
  }
}

/// Confirmation après création : l'emoji en très grand et le code à partager.
class SurpriseCreatedView extends StatelessWidget {
  final String emoji;
  final SurpriseColors colors;
  final String shareCode;
  final VoidCallback onDone;

  const SurpriseCreatedView({
    super.key,
    required this.emoji,
    required this.colors,
    required this.shareCode,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return ColorPage(
      color: colors.base,
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => OverflowBox(
                maxWidth: double.infinity,
                child: Transform.translate(
                  offset: Offset(28, padding.top / 2),
                  child: GiantEmoji(
                    emoji,
                    size: (constraints.maxHeight - padding.top).clamp(0, 360),
                  ),
                ),
              ),
            ),
          ),
          WhitePanel(
            padding: EdgeInsets.fromLTRB(20, 30, 20, 12 + padding.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n.surpriseCreated,
                  style: AppTheme.display.copyWith(fontSize: 34),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  context.l10n.shareCodeHint.replaceAll('\n', ' '),
                  style: AppTheme.body.copyWith(color: AppTheme.muted),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ShareCodeBlock(shareCode: shareCode, colors: colors),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: onDone,
                  child: Text(
                    context.l10n.scratchBackToSurprise,
                    style: const TextStyle(
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
