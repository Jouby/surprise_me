import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/text_formatters.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../../core/widgets/code_entry_layout.dart';
import '../../../../core/widgets/emoji_art.dart';

/// Saisie d'un code de partage. Si [initialCode] est fourni (lien partagé), il
/// est envoyé automatiquement.
class JoinSurpriseScreen extends StatefulWidget {
  /// Retourne `false` si aucun partage ne correspond au code.
  final Future<bool> Function(String code) onJoin;
  final String? initialCode;

  const JoinSurpriseScreen({super.key, required this.onJoin, this.initialCode});

  @override
  State<JoinSurpriseScreen> createState() => _JoinSurpriseScreenState();
}

class _JoinSurpriseScreenState extends State<JoinSurpriseScreen> {
  late final TextEditingController _controller;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialCode ?? '');
    if (widget.initialCode != null && widget.initialCode!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _submit());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || _controller.text.trim().isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final success = await widget.onJoin(_controller.text.trim());
    if (mounted && !success) {
      setState(() {
        _loading = false;
        _error = context.l10n.codeNotFound;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColorPage(
      color: AppTheme.ink,
      body: CodeEntryLayout(
        background: const EmojiMotif('🎁', size: 60, gap: 94),
        panel: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.joinSurpriseTitle, style: AppTheme.title),
            const SizedBox(height: 8),
            Text(
              context.l10n.enterSharedCode,
              style: AppTheme.body.copyWith(color: AppTheme.muted),
            ),
            const SizedBox(height: 18),
            CodeInput(
              controller: _controller,
              label: context.l10n.joinSurpriseTitle,
              formatters: [
                RemoveAccentsFormatter(),
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                UpperCaseTextFormatter(),
              ],
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: _submit,
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              ErrorNote(_error!),
            ],
            const SizedBox(height: 16),
            AppButton(
              label: context.l10n.join,
              loading: _loading,
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
