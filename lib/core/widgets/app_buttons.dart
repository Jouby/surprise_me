import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Bouton plein de l'app : 56 px de haut, texte gras, sans ombre.
class AppButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color background;
  final Color foreground;
  final bool loading;

  const AppButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.background = AppTheme.ink,
    this.foreground = AppTheme.white,
    this.loading = false,
  });

  /// Variante grise, pour l'action secondaire sur fond blanc.
  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.loading = false,
  }) : background = AppTheme.grey,
       foreground = AppTheme.ink;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: loading ? null : onTap,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        disabledBackgroundColor: loading
            ? background
            : background.withValues(alpha: 0.4),
        disabledForegroundColor: foreground.withValues(alpha: 0.8),
        minimumSize: const Size.fromHeight(56),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        textStyle: AppTheme.section,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusButton),
        ),
      ),
      child: loading
          ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: foreground,
              ),
            )
          // Réduit le libellé plutôt que de couper un mot en deux.
          : FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20),
                    const SizedBox(width: 10),
                  ],
                  Text(label, maxLines: 1),
                ],
              ),
            ),
    );
  }
}

/// Bouton rond de 44 px (retour, réglages, partage…).
class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color background;
  final Color foreground;

  const RoundIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.background = AppTheme.white,
    this.foreground = AppTheme.ink,
  });

  const RoundIconButton.grey({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  }) : background = AppTheme.grey,
       foreground = AppTheme.ink;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, size: 21),
      style: IconButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        fixedSize: const Size.square(44),
        minimumSize: const Size.square(44),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

/// Bouton retour rond, avec le libellé d'accessibilité du système.
class RoundBackButton extends StatelessWidget {
  final VoidCallback? onTap;
  final bool grey;
  final bool close;

  const RoundBackButton({
    super.key,
    this.onTap,
    this.grey = false,
    this.close = false,
  });

  @override
  Widget build(BuildContext context) {
    final labels = MaterialLocalizations.of(context);
    return RoundIconButton(
      icon: close ? Icons.close_rounded : Icons.arrow_back_ios_new_rounded,
      tooltip: close ? labels.closeButtonTooltip : labels.backButtonTooltip,
      onTap: onTap ?? () => Navigator.maybePop(context),
      background: grey ? AppTheme.grey : AppTheme.white,
    );
  }
}
