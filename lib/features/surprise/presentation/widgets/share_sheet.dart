import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_layout.dart';

/// Code de partage en grand, avec « Copier » et « Partager ». Utilisé par la
/// feuille de partage et par l'écran de surprise créée.
class ShareCodeBlock extends StatelessWidget {
  final String shareCode;
  final SurpriseColors colors;

  const ShareCodeBlock({
    super.key,
    required this.shareCode,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final link = AppConfig.shareUrl(shareCode);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
          decoration: BoxDecoration(
            color: colors.light,
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SelectableText(
              shareCode,
              style: AppTheme.code.copyWith(fontSize: 38, color: colors.text),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: AppButton.secondary(
                label: context.l10n.copy,
                icon: Icons.copy_rounded,
                onTap: () {
                  Clipboard.setData(ClipboardData(text: link));
                  showAppMessage(context, context.l10n.linkCopied);
                },
              ),
            ),
            Expanded(
              child: AppButton(
                label: context.l10n.share,
                icon: Icons.ios_share_rounded,
                background: colors.base,
                foreground: colors.on,
                onTap: () =>
                    Share.share(context.l10n.shareMessage(link, shareCode)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class ShareSheet extends StatelessWidget {
  final String title;
  final String shareCode;
  final SurpriseColors colors;

  const ShareSheet({
    super.key,
    required this.title,
    required this.shareCode,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.shareSheetTitle(title),
              style: AppTheme.title,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.shareAccessHint.replaceAll('\n', ' '),
              style: AppTheme.body.copyWith(color: AppTheme.muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ShareCodeBlock(shareCode: shareCode, colors: colors),
          ],
        ),
      ),
    );
  }
}
