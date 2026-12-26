import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_buttons.dart';
import 'app_layout.dart';

/// Écran de saisie d'un code : un visuel qui occupe la place libre, et un
/// panneau blanc qui reste au-dessus du clavier.
class CodeEntryLayout extends StatelessWidget {
  final Widget background;
  final Widget panel;

  const CodeEntryLayout({
    super.key,
    required this.background,
    required this.panel,
  });

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Déborde sous les coins arrondis du panneau.
                    Positioned.fill(
                      bottom: -AppTheme.radiusPanel,
                      child: background,
                    ),
                  ],
                ),
              ),
              ConstrainedBox(
                // Laisse toujours le bouton retour visible.
                constraints: BoxConstraints(
                  maxHeight: math.max(
                    0,
                    constraints.maxHeight - padding.top - 60,
                  ),
                ),
                child: WhitePanel(
                  padding: EdgeInsets.fromLTRB(20, 28, 20, 20 + padding.bottom),
                  child: SingleChildScrollView(child: panel),
                ),
              ),
            ],
          ),
          Positioned(
            top: padding.top + 8,
            left: 16,
            child: const RoundBackButton(),
          ),
        ],
      ),
    );
  }
}
