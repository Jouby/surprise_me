import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/game_layout.dart';
import '../../../surprise/presentation/widgets/element_tile.dart';
import '../../domain/entities/puzzle_game_state.dart';

/// Taquin en plein écran. Retourne `true` quand l'image est reconstituée.
///
/// L'image est décodée une seule fois, puis chaque pièce en peint 1/9.
class PuzzleGameScreen extends StatefulWidget {
  final String imageUrl;
  final Color themeColor;

  const PuzzleGameScreen({
    super.key,
    required this.imageUrl,
    required this.themeColor,
  });

  @override
  State<PuzzleGameScreen> createState() => _PuzzleGameScreenState();
}

class _PuzzleGameScreenState extends State<PuzzleGameScreen> {
  static const int _n = PuzzleGameState.gridSize;

  late PuzzleGameState _state;
  late final SurpriseColors _colors;
  late final ImageStream _stream;
  late final ImageStreamListener _listener;
  ImageInfo? _image;
  bool _imageError = false;

  @override
  void initState() {
    super.initState();
    _colors = SurpriseColors(widget.themeColor);
    _state = PuzzleGameState.initial();
    _listener = ImageStreamListener((info, _) {
      _image?.dispose();
      setState(() => _image = info);
    }, onError: (_, __) => setState(() => _imageError = true));
    _stream = NetworkImage(widget.imageUrl).resolve(ImageConfiguration.empty)
      ..addListener(_listener);
  }

  @override
  void dispose() {
    _stream.removeListener(_listener);
    _image?.dispose();
    super.dispose();
  }

  void _slide(int pos) {
    if (_state.isSolved || !_state.canSlide(pos)) return;
    HapticFeedback.selectionClick();
    setState(() => _state = _state.slide(pos));
    if (_state.isSolved) HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final solved = _state.isSolved;
    return GameLayout(
      title: context.l10n.elementTypePuzzle,
      instruction: solved
          ? context.l10n.puzzleSolved
          : context.l10n.puzzleInstruction,
      colors: _colors,
      solved: solved,
      board: LayoutBuilder(
        builder: (context, constraints) {
          final side = math.max(
            0.0,
            math.min(
              constraints.maxWidth - 32,
              math.min(constraints.maxHeight - 60, 460.0),
            ),
          );
          return Column(
            children: [
              const SizedBox(height: 8),
              SizedBox.square(dimension: side, child: _buildGrid(side)),
              const SizedBox(height: 16),
              if (!solved && _image != null)
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        context.l10n.puzzleMovableHint,
                        style: AppTheme.hint.copyWith(color: _colors.on),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      bottom: GameBottomButton(
        colors: _colors,
        solved: solved,
        resetLabel: context.l10n.shuffleAgain,
        onReset: () => setState(() => _state = _state.reset()),
      ),
    );
  }

  Widget _buildGrid(double side) {
    if (_imageError) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        child: const MissingPicture(),
      );
    }
    final image = _image?.image;
    if (image == null) {
      return Center(child: CircularProgressIndicator(color: _colors.on));
    }

    // Une fois l'image complète, les pièces se rejoignent.
    final gap = _state.isSolved ? 0.0 : 8.0;
    final tile = (side - gap * (_n - 1)) / _n;
    final still = MediaQuery.disableAnimationsOf(context);
    return Stack(
      children: [
        for (var pos = 0; pos < _n * _n; pos++)
          AnimatedPositioned(
            key: ValueKey(_state.tiles[pos]),
            duration: still ? Duration.zero : const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            left: (pos % _n) * (tile + gap),
            top: (pos ~/ _n) * (tile + gap),
            width: tile,
            height: tile,
            child: _buildTile(image, pos),
          ),
      ],
    );
  }

  Widget _buildTile(ui.Image image, int pos) {
    final id = _state.tiles[pos];
    final solved = _state.isSolved;
    if (id == PuzzleGameState.blankTile && !solved) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: _colors.dark,
          borderRadius: BorderRadius.circular(12),
        ),
      );
    }
    final movable = !solved && _state.canSlide(pos);
    return Semantics(
      button: movable,
      label: '${id + 1}',
      child: GestureDetector(
        onTap: () => _slide(pos),
        onPanEnd: (_) => _slide(pos),
        child: Container(
          foregroundDecoration: movable
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _colors.on, width: 3),
                )
              : null,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(solved ? 0 : 12),
            child: CustomPaint(painter: _TilePainter(image, id)),
          ),
        ),
      ),
    );
  }
}

/// Peint la pièce [tileId], découpée dans le carré central de l'image.
class _TilePainter extends CustomPainter {
  final ui.Image image;
  final int tileId;

  const _TilePainter(this.image, this.tileId);

  @override
  void paint(Canvas canvas, Size size) {
    const n = PuzzleGameState.gridSize;
    final side = math.min(image.width, image.height) / n;
    final origin = Offset(
      (image.width - side * n) / 2 + (tileId % n) * side,
      (image.height - side * n) / 2 + (tileId ~/ n) * side,
    );
    canvas.drawImageRect(
      image,
      origin & Size.square(side),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_TilePainter old) =>
      old.image != image || old.tileId != tileId;
}
