import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../../core/widgets/game_layout.dart';
import '../../domain/entities/motus_game_state.dart';

/// Jeu Motus en plein écran. Retourne `true` quand le mot est trouvé.
class MotusGameScreen extends StatefulWidget {
  final String word;
  final Color themeColor;

  const MotusGameScreen({
    super.key,
    required this.word,
    required this.themeColor,
  });

  @override
  State<MotusGameScreen> createState() => _MotusGameScreenState();
}

class _MotusGameScreenState extends State<MotusGameScreen> {
  late MotusGameState _state;
  late final SurpriseColors _colors;

  // Disposition AZERTY
  static const _rows = ['AZERTYUIOP', 'QSDFGHJKLM', 'WXCVBN'];

  @override
  void initState() {
    super.initState();
    _colors = SurpriseColors(widget.themeColor);
    _state = MotusGameState.initial(widget.word);
  }

  void _onSubmit() {
    if (_state.currentInput.length != _state.wordLength) return;
    HapticFeedback.lightImpact();
    setState(() => _state = _state.submitGuess());
  }

  void _onRestart() =>
      setState(() => _state = MotusGameState.initial(widget.word));

  @override
  Widget build(BuildContext context) {
    return GameLayout(
      title: context.l10n.motusTitle,
      instruction: context.l10n.motusAttemptsLeft(
        MotusGameState.maxAttempts - _state.guesses.length,
      ),
      colors: _colors,
      solved: _state.isWon,
      onRestart: _state.isWon ? null : _onRestart,
      board: _buildBoard(),
      bottom: _state.isOver
          ? GameResultPanel(
              won: _state.isWon,
              message: _state.isWon
                  ? context.l10n.motusWon
                  : context.l10n.motusLost(_state.word),
              restartLabel: context.l10n.motusRestart,
              onRestart: _onRestart,
            )
          : _buildKeyboard(),
    );
  }

  // ── Grille ────────────────────────────────────────────────────────────────

  Widget _buildBoard() {
    const gap = 6.0;
    const rows = MotusGameState.maxAttempts;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = math.max(1, _state.wordLength);
        final byWidth =
            (constraints.maxWidth - 32 - gap * (columns - 1)) / columns;
        // 40 px pour la légende.
        final byHeight = (constraints.maxHeight - 40 - gap * (rows - 1)) / rows;
        final size = math.min(byWidth, byHeight).clamp(20.0, 56.0);
        return SingleChildScrollView(
          child: Column(
            spacing: gap,
            children: [
              for (var row = 0; row < rows; row++)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: gap,
                  children: [
                    for (var col = 0; col < _state.wordLength; col++)
                      _buildCell(row, col, size),
                  ],
                ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: GuessLegend(colors: _colors),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCell(int row, int col, double size) {
    final guess = row < _state.guesses.length ? _state.guesses[row] : null;
    final letters =
        guess?.letters ??
        (row == _state.guesses.length && !_state.isOver
            ? _state.currentInput
            : '');
    return GuessCell(
      value: col < letters.length ? letters[col] : null,
      mark: switch (guess?.results[col]) {
        TileResult.correct => GuessMark.correct,
        TileResult.present => GuessMark.misplaced,
        TileResult.absent => GuessMark.absent,
        null => null,
      },
      size: size,
      colors: _colors,
    );
  }

  // ── Clavier AZERTY ────────────────────────────────────────────────────────

  Widget _buildKeyboard() {
    final used = _state.usedLetters;
    final complete = _state.currentInput.length == _state.wordLength;
    return WhitePanel(
      padding: EdgeInsets.fromLTRB(
        10,
        16,
        10,
        12 + MediaQuery.paddingOf(context).bottom,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = 5.0;
          final keyWidth = (constraints.maxWidth - gap * 9) / 10;
          return Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              for (final row in _rows)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: gap,
                  children: [
                    for (final letter in row.split(''))
                      SizedBox(
                        width: keyWidth,
                        child: _buildLetterKey(letter, used[letter]),
                      ),
                  ],
                ),
              Row(
                spacing: 8,
                children: [
                  SizedBox(
                    width: 72,
                    child: GameKey(
                      height: 52,
                      background: AppTheme.grey,
                      onTap: () =>
                          setState(() => _state = _state.removeLetter()),
                      child: Icon(
                        Icons.backspace_outlined,
                        semanticLabel: context.l10n.eraseLetter,
                      ),
                    ),
                  ),
                  Expanded(
                    child: GameKey(
                      height: 52,
                      background: complete ? AppTheme.ink : AppTheme.grey,
                      foreground: complete ? AppTheme.white : AppTheme.muted,
                      onTap: complete ? _onSubmit : null,
                      child: Text(context.l10n.validate),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLetterKey(String letter, TileResult? result) {
    final (background, foreground) = switch (result) {
      TileResult.correct => (_colors.base, _colors.on),
      TileResult.present => (AppTheme.misplaced, AppTheme.ink),
      TileResult.absent => (const Color(0xFFD5D3DB), AppTheme.muted),
      null => (_colors.light, AppTheme.ink),
    };
    return GameKey(
      height: 46,
      radius: 9,
      fontSize: 17,
      background: background,
      foreground: foreground,
      onTap: () => setState(() => _state = _state.addLetter(letter)),
      child: Text(letter),
    );
  }
}
