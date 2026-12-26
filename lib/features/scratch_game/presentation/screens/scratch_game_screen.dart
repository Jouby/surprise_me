import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/emoji_art.dart';
import '../../../../core/widgets/game_layout.dart';
import '../../../surprise/presentation/widgets/element_tile.dart';
import '../../../surprise/presentation/widgets/element_type_ui.dart';

/// Jeu Gratte-moi en plein écran.
/// [content] est soit un texte libre, soit une URL d'image (commence par http).
/// Retourne `true` quand le grattage est terminé.
class ScratchGameScreen extends StatefulWidget {
  final String content;
  final String emoji;
  final Color themeColor;

  const ScratchGameScreen({
    super.key,
    required this.content,
    required this.emoji,
    required this.themeColor,
  });

  /// Part de la surface à gratter pour tout révéler.
  static const double revealThreshold = 0.95;

  @override
  State<ScratchGameScreen> createState() => _ScratchGameScreenState();
}

class _ScratchGameScreenState extends State<ScratchGameScreen>
    with SingleTickerProviderStateMixin {
  static const double _brushRadius = 32;
  static const int _gridRes = 50;

  late final SurpriseColors _colors;
  late final AnimationController _reveal;

  /// Un trait par geste, pour que le grattage reste continu même rapide.
  final List<List<Offset>> _strokes = [];
  final Set<int> _scratchedCells = {};
  int _version = 0;
  bool _done = false;
  Size _area = Size.zero;

  double get _ratio => _scratchedCells.length / (_gridRes * _gridRes);

  @override
  void initState() {
    super.initState();
    _colors = SurpriseColors(widget.themeColor);
    _reveal = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  // ── Grattage ──────────────────────────────────────────────────────────────

  void _start(DragStartDetails d) {
    if (_done) return;
    setState(() {
      _strokes.add([d.localPosition]);
      _markCells(d.localPosition);
      _version++;
    });
  }

  void _move(DragUpdateDetails d) {
    if (_done || _strokes.isEmpty) return;
    final from = _strokes.last.last;
    final to = d.localPosition;
    final steps = math.max(1, ((to - from).distance / _brushRadius).ceil());
    setState(() {
      for (var i = 1; i <= steps; i++) {
        _markCells(Offset.lerp(from, to, i / steps)!);
      }
      _strokes.last.add(to);
      _version++;
    });
    if (_ratio >= ScratchGameScreen.revealThreshold) {
      HapticFeedback.mediumImpact();
      setState(() => _done = true);
      _reveal.forward();
    }
  }

  void _markCells(Offset pos) {
    if (_area.isEmpty) return;
    final cellW = _area.width / _gridRes;
    final cellH = _area.height / _gridRes;
    final col = (pos.dx / cellW).floor();
    final row = (pos.dy / cellH).floor();
    final radiusCols = (_brushRadius / cellW).ceil();
    final radiusRows = (_brushRadius / cellH).ceil();
    for (var r = row - radiusRows; r <= row + radiusRows; r++) {
      if (r < 0 || r >= _gridRes) continue;
      for (var c = col - radiusCols; c <= col + radiusCols; c++) {
        if (c >= 0 && c < _gridRes) _scratchedCells.add(r * _gridRes + c);
      }
    }
  }

  void _restart() {
    setState(() {
      _strokes.clear();
      _scratchedCells.clear();
      _version++;
    });
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return GameLayout(
      title: context.l10n.elementTypeScratch,
      instruction: _done
          ? (isImageUrl(widget.content)
                ? context.l10n.scratchRevealedImage
                : context.l10n.scratchRevealed)
          : context.l10n.scratchHint,
      colors: _colors,
      solved: _done,
      board: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(
          children: [
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 440),
                child: _buildScratchArea(),
              ),
            ),
            const SizedBox(height: 18),
            _buildProgress(),
          ],
        ),
      ),
      bottom: GameBottomButton(
        colors: _colors,
        solved: _done,
        resetLabel: context.l10n.scratchRestart,
        onReset: _restart,
      ),
    );
  }

  Widget _buildScratchArea() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: LayoutBuilder(
        builder: (context, constraints) {
          _area = constraints.biggest;
          return Stack(
            fit: StackFit.expand,
            children: [
              _buildContent(),
              FadeTransition(
                opacity: ReverseAnimation(_reveal),
                child: IgnorePointer(
                  ignoring: _done,
                  child: GestureDetector(
                    onPanStart: _start,
                    onPanUpdate: _move,
                    child: CustomPaint(
                      painter: _ScratchPainter(
                        emoji: widget.emoji,
                        strokes: _strokes,
                        brushRadius: _brushRadius,
                        version: _version,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildContent() {
    if (isImageUrl(widget.content)) {
      return Image.network(
        widget.content,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const MissingPicture(),
      );
    }
    return Container(
      color: AppTheme.white,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Text(
          widget.content,
          textAlign: TextAlign.center,
          style: AppTheme.title.copyWith(fontSize: 32, height: 1.15),
        ),
      ),
    );
  }

  Widget _buildProgress() {
    final percent = _done ? 100 : (_ratio * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.scratchProgress(percent),
          style: AppTheme.section.copyWith(fontSize: 15, color: _colors.on),
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: percent / 100,
          minHeight: 9,
          borderRadius: BorderRadius.circular(5),
          backgroundColor: _colors.dark,
          color: _colors.on,
        ),
      ],
    );
  }
}

// ── Calque argenté ────────────────────────────────────────────────────────────

class _ScratchPainter extends CustomPainter {
  final String emoji;
  final List<List<Offset>> strokes;
  final double brushRadius;
  final int version;

  const _ScratchPainter({
    required this.emoji,
    required this.strokes,
    required this.brushRadius,
    required this.version,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.saveLayer(area, Paint());
    canvas.drawPicture(_foil(size));

    final erase = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = brushRadius * 2;
    for (final stroke in strokes) {
      if (stroke.length == 1) {
        canvas.drawCircle(
          stroke.first,
          brushRadius,
          Paint()..blendMode = BlendMode.clear,
        );
      } else {
        canvas.drawPath(Path()..addPolygon(stroke, false), erase);
      }
    }
    canvas.restore();
  }

  // Le calque ne change qu'avec l'emoji et la taille : on le garde entre deux
  // images pour que le grattage reste fluide.
  static ui.Picture? _picture;
  static (String, Size)? _pictureKey;

  ui.Picture _foil(Size size) {
    final key = (emoji, size);
    if (_picture != null && _pictureKey == key) return _picture!;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFC4C5CF),
    );
    // Deux reflets en diagonale.
    final shine = Paint()..color = const Color(0xFFD9DAE1);
    for (final y in [0.32, 0.86]) {
      canvas.drawPath(
        Path()..addPolygon([
          Offset(0, size.height * y),
          Offset(size.width, size.height * y - size.width * 0.5),
          Offset(size.width, size.height * y - size.width * 0.34),
          Offset(0, size.height * y + size.width * 0.16),
        ], true),
        shine,
      );
    }
    EmojiMotif.paint(canvas, size, emoji, size: 42, gap: 76, opacity: 0.6);
    _picture?.dispose();
    _pictureKey = key;
    return _picture = recorder.endRecording();
  }

  @override
  bool shouldRepaint(_ScratchPainter old) =>
      old.version != version || old.emoji != emoji;
}
