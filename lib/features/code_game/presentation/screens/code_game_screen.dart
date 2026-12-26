import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../../core/widgets/game_layout.dart';
import '../../domain/entities/code_game_state.dart';

/// Jeu Code secret (Mastermind simplifié) en plein écran. Retourne `true`
/// quand le code est trouvé.
class CodeGameScreen extends StatefulWidget {
  final String code;
  final Color themeColor;

  const CodeGameScreen({
    super.key,
    required this.code,
    required this.themeColor,
  });

  @override
  State<CodeGameScreen> createState() => _CodeGameScreenState();
}

class _CodeGameScreenState extends State<CodeGameScreen> {
  late CodeGameState _state;
  late final SurpriseColors _colors;

  @override
  void initState() {
    super.initState();
    _colors = SurpriseColors(widget.themeColor);
    _state = CodeGameState.initial(widget.code);
  }

  void _submit() {
    if (_state.currentInput.length != CodeGameState.codeLength) return;
    HapticFeedback.lightImpact();
    setState(() => _state = _state.submitGuess());
  }

  void _restart() =>
      setState(() => _state = CodeGameState.initial(widget.code));

  @override
  Widget build(BuildContext context) {
    return GameLayout(
      title: context.l10n.elementTypeCodeGame,
      instruction: context.l10n.codeGameAttemptsLeft(
        CodeGameState.maxAttempts - _state.guesses.length,
      ),
      colors: _colors,
      solved: _state.isWon,
      onRestart: _state.isWon ? null : _restart,
      board: _buildBoard(),
      bottom: _state.isOver
          ? GameResultPanel(
              won: _state.isWon,
              message: _state.isWon
                  ? context.l10n.codeGameWon
                  : context.l10n.codeGameLost(widget.code),
              restartLabel: context.l10n.codeGameRestart,
              onRestart: _restart,
            )
          : _buildNumpad(),
    );
  }

  // ── Grille ────────────────────────────────────────────────────────────────

  Widget _buildBoard() {
    const gap = 6.0;
    const rows = CodeGameState.maxAttempts;
    return LayoutBuilder(
      builder: (context, constraints) {
        // 40 px pour la légende.
        final byHeight = (constraints.maxHeight - 40 - gap * (rows - 1)) / rows;
        final size = byHeight.clamp(28.0, 52.0);
        return SingleChildScrollView(
          child: Column(
            spacing: gap,
            children: [
              for (var row = 0; row < rows; row++)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: gap,
                  children: [
                    for (var col = 0; col < CodeGameState.codeLength; col++)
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
    final digits =
        guess?.digits ??
        (row == _state.guesses.length && !_state.isOver
            ? _state.currentInput
            : '');
    return GuessCell(
      value: col < digits.length ? digits[col] : null,
      mark: switch (guess?.results[col]) {
        PegResult.correct => GuessMark.correct,
        PegResult.present => GuessMark.misplaced,
        PegResult.absent => GuessMark.absent,
        null => null,
      },
      size: size,
      colors: _colors,
    );
  }

  // ── Pavé numérique ────────────────────────────────────────────────────────

  Widget _buildNumpad() {
    final complete = _state.currentInput.length == CodeGameState.codeLength;
    // Touches plus basses sur les petits écrans, pour laisser voir la grille.
    final height = math.min(56.0, MediaQuery.sizeOf(context).height * 0.066);
    Widget digit(String d) => GameKey(
      height: height,
      radius: 16,
      fontSize: 24,
      background: _colors.light,
      onTap: () => setState(() => _state = _state.addDigit(d)),
      child: Text(d),
    );
    final keys = [
      for (final row in ['123', '456', '789'])
        [for (final d in row.split('')) digit(d)],
      [
        GameKey(
          height: height,
          radius: 16,
          background: AppTheme.grey,
          onTap: () => setState(() => _state = _state.removeDigit()),
          child: Icon(
            Icons.backspace_outlined,
            semanticLabel: context.l10n.eraseLetter,
          ),
        ),
        digit('0'),
        GameKey(
          height: height,
          radius: 16,
          background: complete ? AppTheme.ink : AppTheme.grey,
          foreground: complete ? AppTheme.white : AppTheme.muted,
          onTap: complete ? _submit : null,
          child: Text(context.l10n.codeGameValidate),
        ),
      ],
    ];
    return WhitePanel(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        12 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          for (final row in keys)
            Row(
              spacing: 8,
              children: [for (final key in row) Expanded(child: key)],
            ),
        ],
      ),
    );
  }
}
