import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../utils/color_utils.dart';
import 'app_buttons.dart';
import 'app_layout.dart';

/// Page commune aux jeux : la couleur de la surprise en fond, une consigne,
/// le plateau, et une zone d'action en bas.
///
/// Quand [solved] est vrai, tout retour (bouton, geste système) renvoie `true`
/// à l'écran appelant, pour ne jamais perdre une victoire.
class GameLayout extends StatelessWidget {
  final String title;
  final String instruction;
  final SurpriseColors colors;
  final bool solved;
  final Widget board;
  final Widget bottom;
  final VoidCallback? onRestart;

  const GameLayout({
    super.key,
    required this.title,
    required this.instruction,
    required this.colors,
    required this.solved,
    required this.board,
    required this.bottom,
    this.onRestart,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope<bool>(
      canPop: !solved,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, true);
      },
      child: ColorPage(
        color: colors.base,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    const RoundBackButton(),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: AppTheme.section.copyWith(color: colors.on),
                      ),
                    ),
                    if (onRestart != null)
                      RoundIconButton(
                        icon: Icons.refresh_rounded,
                        tooltip: context.l10n.motusRestart,
                        background: colors.dark,
                        foreground: colors.onDark,
                        onTap: onRestart,
                      )
                    else
                      const SizedBox(width: 44),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                child: Text(
                  instruction,
                  textAlign: TextAlign.center,
                  style: AppTheme.body.copyWith(color: colors.on),
                ),
              ),
              Expanded(child: board),
              bottom,
            ],
          ),
        ),
      ),
    );
  }
}

/// Bouton du bas : mélanger ou recommencer, puis revenir une fois résolu.
class GameBottomButton extends StatelessWidget {
  final SurpriseColors colors;
  final bool solved;
  final String resetLabel;
  final VoidCallback onReset;

  const GameBottomButton({
    super.key,
    required this.colors,
    required this.solved,
    required this.resetLabel,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return BottomActions(
      color: colors.base,
      children: [
        Expanded(
          child: solved
              ? AppButton(
                  label: context.l10n.scratchBackToSurprise,
                  background: AppTheme.white,
                  foreground: AppTheme.ink,
                  onTap: () => Navigator.pop(context, true),
                )
              : AppButton(
                  label: resetLabel,
                  icon: Icons.shuffle_rounded,
                  background: colors.dark,
                  foreground: colors.onDark,
                  onTap: onReset,
                ),
        ),
      ],
    );
  }
}

/// Panneau blanc de fin de partie, pour les jeux à tentatives.
class GameResultPanel extends StatelessWidget {
  final bool won;
  final String message;
  final String restartLabel;
  final VoidCallback onRestart;

  const GameResultPanel({
    super.key,
    required this.won,
    required this.message,
    required this.restartLabel,
    required this.onRestart,
  });

  @override
  Widget build(BuildContext context) {
    return WhitePanel(
      padding: EdgeInsets.fromLTRB(
        20,
        28,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AppTheme.title,
            ),
          ),
          const SizedBox(height: 20),
          won
              ? AppButton(
                  label: context.l10n.scratchBackToSurprise,
                  onTap: () => Navigator.pop(context, true),
                )
              : AppButton(
                  label: restartLabel,
                  icon: Icons.refresh_rounded,
                  onTap: onRestart,
                ),
        ],
      ),
    );
  }
}

/// Résultat d'une case : bien placé, mal placé ou absent.
enum GuessMark { correct, misplaced, absent }

/// Case d'une grille de tentatives. « Mal placé » est un rond : la forme
/// suffit à distinguer les résultats sans se fier à la couleur.
class GuessCell extends StatelessWidget {
  final String? value;
  final GuessMark? mark;
  final double size;
  final SurpriseColors colors;

  const GuessCell({
    super.key,
    required this.value,
    required this.mark,
    required this.size,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final (background, foreground, border) = switch (mark) {
      GuessMark.correct => (AppTheme.white, colors.text, null),
      GuessMark.misplaced => (AppTheme.misplaced, AppTheme.ink, null),
      GuessMark.absent => (
        colors.dark,
        colors.onDark.withValues(alpha: 0.85),
        null,
      ),
      null => (
        Colors.transparent,
        colors.on,
        colors.on.withValues(alpha: value == null ? 0.45 : 1),
      ),
    };
    final l = context.l10n;
    return Semantics(
      label: switch (mark) {
        GuessMark.correct => '$value, ${l.wellPlaced}',
        GuessMark.misplaced => '$value, ${l.misplaced}',
        _ => value,
      },
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(
            mark == GuessMark.misplaced ? size / 2 : size * 0.22,
          ),
          border: border == null ? null : Border.all(color: border, width: 2),
        ),
        child: value == null
            ? null
            : Text(
                value!,
                textScaler: TextScaler.noScaling,
                style: AppTheme.section.copyWith(
                  fontSize: size * 0.5,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  color: foreground,
                ),
              ),
      ),
    );
  }
}

/// Légende des grilles de tentatives.
class GuessLegend extends StatelessWidget {
  final SurpriseColors colors;

  const GuessLegend({super.key, required this.colors});

  @override
  Widget build(BuildContext context) {
    Widget item(Color color, double radius, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
        Text(label, style: AppTheme.hint.copyWith(color: colors.on)),
      ],
    );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 20,
      runSpacing: 6,
      children: [
        item(AppTheme.white, 4, context.l10n.wellPlaced),
        item(AppTheme.misplaced, 8, context.l10n.misplaced),
      ],
    );
  }
}

/// Touche de clavier ou de pavé numérique.
class GameKey extends StatelessWidget {
  final Widget child;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;
  final double height;
  final double radius;
  final double fontSize;

  const GameKey({
    super.key,
    required this.child,
    required this.background,
    required this.onTap,
    required this.height,
    this.foreground = AppTheme.ink,
    this.radius = 14,
    this.fontSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Center(
            child: IconTheme.merge(
              data: IconThemeData(color: foreground, size: 22),
              child: DefaultTextStyle(
                style: AppTheme.section.copyWith(
                  fontSize: fontSize,
                  color: foreground,
                ),
                child: MediaQuery.withNoTextScaling(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
