import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Emoji affiché comme une illustration : très grand, légèrement penché, et
/// insensible au réglage de taille du texte.
class GiantEmoji extends StatelessWidget {
  final String emoji;
  final double size;
  final double degrees;

  const GiantEmoji(
    this.emoji, {
    super.key,
    required this.size,
    this.degrees = -10,
  });

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Transform.rotate(
        angle: degrees * math.pi / 180,
        child: SizedBox.square(
          dimension: size,
          child: FittedBox(
            child: Text(
              emoji,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(fontSize: 100, height: 1.15),
            ),
          ),
        ),
      ),
    );
  }
}

/// Motif « papier cadeau » : l'emoji répété en quinconce.
class EmojiMotif extends StatelessWidget {
  final String emoji;
  final double size;
  final double gap;
  final double opacity;

  const EmojiMotif(
    this.emoji, {
    super.key,
    this.size = 28,
    this.gap = 54,
    this.opacity = 1,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _MotifPainter(emoji, size, gap, opacity),
        size: Size.infinite,
      ),
    );
  }

  /// Dessine le motif dans [canvas], sur toute la surface [area].
  static void paint(
    Canvas canvas,
    Size area,
    String emoji, {
    double size = 28,
    double gap = 54,
    double opacity = 1,
  }) {
    final text = TextPainter(
      text: TextSpan(
        text: emoji,
        style: TextStyle(fontSize: size),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    final bounds = Offset.zero & area;
    canvas.save();
    canvas.clipRect(bounds);
    if (opacity < 1) {
      canvas.saveLayer(
        bounds,
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
      );
    }
    var row = 0;
    for (var y = -size * 0.3; y < area.height; y += gap * 0.82) {
      var col = 0;
      for (
        var x = -size * 0.3 + (row.isOdd ? gap / 2 : 0);
        x < area.width;
        x += gap
      ) {
        canvas.save();
        canvas.translate(x + size / 2, y + size / 2);
        canvas.rotate(((row + col).isOdd ? -14 : 12) * math.pi / 180);
        text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
        canvas.restore();
        col++;
      }
      row++;
    }
    if (opacity < 1) canvas.restore();
    canvas.restore();
    text.dispose();
  }
}

class _MotifPainter extends CustomPainter {
  final String emoji;
  final double emojiSize;
  final double gap;
  final double opacity;

  // Redessine si la police emoji arrive après coup (chargée à la demande sur
  // le web).
  _MotifPainter(this.emoji, this.emojiSize, this.gap, this.opacity)
    : super(repaint: PaintingBinding.instance.systemFonts);

  @override
  void paint(Canvas canvas, Size size) => EmojiMotif.paint(
    canvas,
    size,
    emoji,
    size: emojiSize,
    gap: gap,
    opacity: opacity,
  );

  @override
  bool shouldRepaint(_MotifPainter old) =>
      old.emoji != emoji ||
      old.emojiSize != emojiSize ||
      old.gap != gap ||
      old.opacity != opacity;
}
