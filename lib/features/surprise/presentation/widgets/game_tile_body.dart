import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/solved_games_store.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../domain/entities/surprise_element.dart';
import 'element_tile.dart';
import 'element_type_ui.dart';

/// Corps de la carte d'un jeu : un bouton pour jouer en plein écran, puis la
/// solution une fois le jeu résolu (état persisté).
class GameTileBody extends StatefulWidget {
  final SurpriseElement element;
  final String emoji;
  final SurpriseColors colors;
  final VoidCallback? onSolved;

  const GameTileBody({
    super.key,
    required this.element,
    required this.emoji,
    required this.colors,
    this.onSolved,
  });

  @override
  State<GameTileBody> createState() => _GameTileBodyState();
}

class _GameTileBodyState extends State<GameTileBody> {
  final _store = SolvedGamesStore();
  bool? _solved; // null = chargement en cours

  ElementType get _type => widget.element.type;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final solved = await _store.isSolved(_type, widget.element.id);
    if (mounted) setState(() => _solved = solved);
  }

  Future<void> _play() async {
    final won = await context.push<bool>(
      '/game',
      extra: GameRouteArgs(
        type: _type,
        content: widget.element.content,
        emoji: widget.emoji,
        themeColor: widget.colors.base,
      ),
    );
    if (won != true) return;
    await _store.markSolved(_type, widget.element.id);
    if (!mounted) return;
    setState(() => _solved = true);
    widget.onSolved?.call();
  }

  @override
  Widget build(BuildContext context) {
    return switch (_solved) {
      null => const SizedBox(height: 56),
      false => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: AppButton(
          label: _playLabel(context),
          icon: Icons.play_arrow_rounded,
          background: widget.colors.base,
          foreground: widget.colors.on,
          onTap: _play,
        ),
      ),
      true => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ElementContent(widget.element, showGameName: false),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                size: 17,
                color: AppTheme.muted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(_solvedLabel(context), style: AppTheme.hint),
              ),
            ],
          ),
        ],
      ),
    };
  }

  String _playLabel(BuildContext context) {
    final l = context.l10n;
    return switch (_type) {
      ElementType.motusGame => l.playMotus,
      ElementType.codeGame => l.codeGamePlay,
      ElementType.scratchGame => l.scratchPlay,
      ElementType.wordGame => l.playWordGame,
      ElementType.puzzle => l.playPuzzle,
      _ => '',
    };
  }

  String _solvedLabel(BuildContext context) {
    final l = context.l10n;
    return switch (_type) {
      ElementType.motusGame || ElementType.wordGame => l.motusRevealed,
      ElementType.codeGame => l.codeGameSolved,
      ElementType.scratchGame =>
        widget.element.hasImageContent
            ? l.scratchRevealedImage
            : l.scratchRevealed,
      ElementType.puzzle => l.puzzleSolved,
      _ => '',
    };
  }
}
