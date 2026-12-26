import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../../core/widgets/emoji_art.dart';
import '../../../unlock/presentation/providers/unlock_provider.dart';
import '../../domain/entities/surprise.dart';

/// Bloc de l'accueil : la couleur de la surprise et son emoji en grand.
class SurpriseCard extends StatelessWidget {
  final Surprise surprise;
  final VoidCallback onTap;
  final bool isOwner;

  const SurpriseCard({
    super.key,
    required this.surprise,
    required this.onTap,
    this.isOwner = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = SurpriseColors.fromHex(surprise.color);
    final total = surprise.elements.length;
    final unlockProvider = context.watch<UnlockProvider>();
    final unlocked = surprise.elements
        .where((e) => unlockProvider.isUnlocked(surprise.id, e.unlockCode))
        .length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Material(
        color: colors.base,
        borderRadius: BorderRadius.circular(AppTheme.radiusBlock),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                right: -22,
                top: 12,
                child: GiantEmoji(surprise.emoji, size: 148),
              ),
              Container(
                constraints: const BoxConstraints(minHeight: 132),
                alignment: Alignment.bottomLeft,
                padding: const EdgeInsets.fromLTRB(20, 18, 140, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      surprise.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.title.copyWith(
                        fontSize: 24,
                        height: 1.06,
                        color: colors.on,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      isOwner
                          ? context.l10n.elementsTotal(total)
                          : context.l10n.revealedCount(unlocked, total),
                      style: AppTheme.body.copyWith(
                        fontSize: 15,
                        height: 1.2,
                        color: colors.on,
                      ),
                    ),
                    if (!isOwner && total > 0) ...[
                      const SizedBox(height: 10),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 150),
                        child: SegmentedProgress(
                          value: unlocked,
                          total: total,
                          on: colors.on,
                          off: colors.dark,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
