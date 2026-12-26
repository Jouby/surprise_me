import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/emoji_art.dart';
import '../../domain/entities/surprise.dart';

/// En-tête d'une surprise : l'emoji géant, coupé par le bord droit, et le
/// titre. En défilant, il se replie sur une barre avec le titre en petit.
class SurpriseHeader extends StatelessWidget {
  final Surprise surprise;
  final SurpriseColors colors;
  final Widget leading;
  final List<Widget> actions;

  const SurpriseHeader({
    super.key,
    required this.surprise,
    required this.colors,
    required this.leading,
    required this.actions,
  });

  static const double _barHeight = 60;
  static const double _expandedHeight = 246;

  /// Les titres longs passent en plus petit plutôt que d'être coupés.
  static double titleSize(String title) {
    if (title.length > 44) return 27;
    if (title.length > 26) return 32;
    return 38;
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return SliverAppBar(
      pinned: true,
      automaticallyImplyLeading: false,
      toolbarHeight: _barHeight,
      expandedHeight: _expandedHeight,
      backgroundColor: colors.base,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: AppTheme.overlayFor(colors.base),
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          const range = _expandedHeight - _barHeight;
          final open = ((constraints.maxHeight - top - _barHeight) / range)
              .clamp(0.0, 1.0);
          final fade = ((open - 0.25) / 0.5).clamp(0.0, 1.0);
          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              if (fade > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: top + _expandedHeight,
                  child: Opacity(opacity: fade, child: _buildArt(top)),
                ),
              Positioned(
                top: top + (_barHeight - 44) / 2,
                left: 16,
                right: 16,
                child: Row(
                  children: [
                    leading,
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: open < 0.2
                            ? Text(
                                surprise.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: AppTheme.section.copyWith(
                                  color: colors.on,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                    for (final action in actions)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: action,
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildArt(double top) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          right: -28,
          bottom: 4,
          child: GiantEmoji(surprise.emoji, size: 224),
        ),
        Positioned(
          left: 20,
          right: 130,
          top: top + _barHeight,
          bottom: 28,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              header: true,
              child: Text(
                surprise.title,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                textScaler: TextScaler.noScaling,
                style: AppTheme.display.copyWith(
                  fontSize: titleSize(surprise.title),
                  color: colors.on,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
