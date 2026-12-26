import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/game_layout.dart';
import '../../domain/entities/word_game_state.dart';

/// Jeu du mot mêlé en plein écran : glisser une lettre vers une case, ou la
/// toucher pour la poser dans la première case libre. Retourne `true` quand le
/// mot est reconstitué.
class WordGameScreen extends StatefulWidget {
  final String word;
  final Color themeColor;

  const WordGameScreen({
    super.key,
    required this.word,
    required this.themeColor,
  });

  @override
  State<WordGameScreen> createState() => _WordGameScreenState();
}

class _WordGameScreenState extends State<WordGameScreen> {
  late WordGameState _state;
  late final SurpriseColors _colors;

  /// Légère rotation de chaque lettre, comme des jetons posés sur une table.
  static const _angles = [-7.0, 5.0, 8.0, -5.0, 6.0, -8.0];

  @override
  void initState() {
    super.initState();
    _colors = SurpriseColors(widget.themeColor);
    _state = WordGameState.initial(widget.word);
  }

  void _update(WordGameState next) {
    if (_state.isSolved) return;
    HapticFeedback.selectionClick();
    setState(() => _state = next);
    if (next.isSolved) HapticFeedback.mediumImpact();
  }

  void _placeInFirstFreeSlot(int poolIndex) {
    final slot = _state.slots.indexOf(null);
    if (slot != -1) _update(_state.place(poolIndex, slot));
  }

  @override
  Widget build(BuildContext context) {
    final solved = _state.isSolved;
    return GameLayout(
      title: context.l10n.elementTypeWordGame,
      instruction: solved
          ? context.l10n.congratulations
          : context.l10n.wordGameInstruction,
      colors: _colors,
      solved: solved,
      board: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            children: [_buildSlots(), const SizedBox(height: 56), _buildPool()],
          ),
        ),
      ),
      bottom: GameBottomButton(
        colors: _colors,
        solved: solved,
        resetLabel: context.l10n.shuffleAgain,
        onReset: () => _update(_state.reset()),
      ),
    );
  }

  // ── Cases réponse ─────────────────────────────────────────────────────────

  Widget _buildSlots() {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 7.0;
        final count = math.max(1, _state.word.length);
        final perRow = math.min(count, 8);
        final width = math.min(
          56.0,
          (constraints.maxWidth - gap * (perRow - 1)) / perRow,
        );
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < _state.word.length; i++)
              DragTarget<int>(
                onAcceptWithDetails: (d) => _update(_state.place(d.data, i)),
                builder: (context, candidates, _) =>
                    _buildSlot(i, width, hovered: candidates.isNotEmpty),
              ),
          ],
        );
      },
    );
  }

  Widget _buildSlot(int i, double width, {required bool hovered}) {
    final letter = _state.slots[i];
    return GestureDetector(
      onTap: letter == null ? null : () => _update(_state.recall(i)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: width,
        height: width * 1.18,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: letter != null ? AppTheme.white : _colors.dark,
          borderRadius: BorderRadius.circular(width * 0.24),
          border: hovered ? Border.all(color: _colors.on, width: 3) : null,
        ),
        child: letter == null
            ? null
            : Text(
                letter,
                textScaler: TextScaler.noScaling,
                style: AppTheme.title.copyWith(
                  fontSize: width * 0.56,
                  color: _colors.text,
                ),
              ),
      ),
    );
  }

  // ── Lettres à placer ──────────────────────────────────────────────────────

  Widget _buildPool() {
    final size = _state.word.length <= 6
        ? 84.0
        : _state.word.length <= 9
        ? 72.0
        : 58.0;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      runSpacing: 18,
      children: [
        for (var i = 0; i < _state.pool.length; i++)
          if (_state.pool[i] case final letter?)
            Draggable<int>(
              data: i,
              feedback: _LetterTile(letter: letter, size: size),
              childWhenDragging: _EmptySpot(size: size, color: _colors.on),
              child: GestureDetector(
                onTap: () => _placeInFirstFreeSlot(i),
                child: Transform.rotate(
                  angle: _angles[i % _angles.length] * math.pi / 180,
                  child: _LetterTile(letter: letter, size: size),
                ),
              ),
            )
          else if (!_state.isSolved)
            _EmptySpot(size: size, color: _colors.on),
      ],
    );
  }
}

class _LetterTile extends StatelessWidget {
  final String letter;
  final double size;

  const _LetterTile({required this.letter, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: Text(
        letter,
        textScaler: TextScaler.noScaling,
        style: AppTheme.title.copyWith(
          fontSize: size * 0.48,
          // L'aperçu glissé est dessiné hors du Scaffold.
          decoration: TextDecoration.none,
        ),
      ),
    );
  }
}

class _EmptySpot extends StatelessWidget {
  final double size;
  final Color color;

  const _EmptySpot({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.25),
        border: Border.all(color: color.withValues(alpha: 0.45), width: 2),
      ),
    );
  }
}
