import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/emoji_art.dart';
import '../../domain/entities/surprise_element.dart';
import 'element_type_ui.dart';
import 'game_tile_body.dart';

/// Carte d'un élément sur la page d'une surprise : blanche quand il est
/// révélé, couverte du motif emoji tant qu'il est verrouillé.
class ElementTile extends StatelessWidget {
  final SurpriseElement element;
  final bool isUnlocked;
  final bool ownerMode;
  final String emoji;
  final SurpriseColors colors;

  /// Appelé automatiquement quand un jeu est résolu, pour débloquer l'élément.
  final VoidCallback? onGameSolved;

  const ElementTile({
    super.key,
    required this.element,
    required this.isUnlocked,
    required this.emoji,
    required this.colors,
    this.ownerMode = false,
    this.onGameSolved,
  });

  @override
  Widget build(BuildContext context) {
    final revealed = isUnlocked || ownerMode;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        child: revealed ? _buildRevealed() : _buildLocked(context),
      ),
    );
  }

  Widget _buildRevealed() {
    return Container(
      width: double.infinity,
      color: AppTheme.white,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: ElementHeading(element, color: colors.text)),
              if (ownerMode) ...[
                const SizedBox(width: 8),
                _UnlockCodeBadge(code: element.unlockCode),
              ],
            ],
          ),
          const SizedBox(height: 6),
          if (element.type.isGame && !ownerMode)
            GameTileBody(
              element: element,
              emoji: emoji,
              colors: colors,
              onSolved: onGameSolved,
            )
          else
            ElementContent(element),
        ],
      ),
    );
  }

  Widget _buildLocked(BuildContext context) {
    return Semantics(
      container: true,
      label: '${element.label}. ${context.l10n.enterCodeToReveal}',
      excludeSemantics: true,
      child: ColoredBox(
        color: colors.dark,
        child: Stack(
          children: [
            Positioned.fill(child: EmojiMotif(emoji)),
            Container(
              constraints: const BoxConstraints(minHeight: 92),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.all(14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock_outline_rounded, size: 18),
                    const SizedBox(width: 9),
                    Flexible(
                      child: Text(
                        element.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.section,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Icône du type et titre de l'élément, dans la couleur de la surprise.
class ElementHeading extends StatelessWidget {
  final SurpriseElement element;
  final Color color;

  const ElementHeading(this.element, {super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(element.type.icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            element.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.section.copyWith(fontSize: 15, color: color),
          ),
        ),
      ],
    );
  }
}

/// Contenu révélé d'un élément. Pour un jeu, c'est sa solution : à n'afficher
/// qu'au créateur ou à un joueur qui l'a résolu.
class ElementContent extends StatelessWidget {
  final SurpriseElement element;
  final bool showGameName;

  const ElementContent(this.element, {super.key, this.showGameName = true});

  @override
  Widget build(BuildContext context) {
    final gameName = element.type.isGame && showGameName
        ? element.type.label(context)
        : null;
    final style = element.type == ElementType.text
        ? AppTheme.section.copyWith(fontSize: 18, height: 1.35)
        : AppTheme.section.copyWith(fontSize: 20);

    if (element.hasImageContent) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (gameName != null) ...[
            Text(gameName, style: style),
            const SizedBox(height: 8),
          ],
          RemotePicture(element.content),
        ],
      );
    }
    return Text(
      gameName != null ? '$gameName : ${element.content}' : element.content,
      style: style,
    );
  }
}

/// Image distante, avec un repère si elle ne peut pas être chargée.
class RemotePicture extends StatelessWidget {
  final String url;
  final double height;

  const RemotePicture(this.url, {super.key, this.height = 200});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.network(
        url,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        loadingBuilder: (_, child, progress) => progress == null
            ? child
            : Container(
                height: height,
                color: AppTheme.grey,
                alignment: Alignment.center,
                child: const CircularProgressIndicator(strokeWidth: 2.5),
              ),
        errorBuilder: (context, _, __) =>
            SizedBox(height: height, child: const MissingPicture()),
      ),
    );
  }
}

class MissingPicture extends StatelessWidget {
  const MissingPicture({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.grey,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.broken_image_outlined,
            size: 32,
            color: AppTheme.muted,
          ),
          const SizedBox(height: 8),
          Text(context.l10n.imageNotFound, style: AppTheme.hint),
        ],
      ),
    );
  }
}

// ─── Badge code de déverrouillage (mode propriétaire) ────────────────────────

class _UnlockCodeBadge extends StatefulWidget {
  final String code;
  const _UnlockCodeBadge({required this.code});

  @override
  State<_UnlockCodeBadge> createState() => _UnlockCodeBadgeState();
}

class _UnlockCodeBadgeState extends State<_UnlockCodeBadge> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final foreground = _visible ? AppTheme.white : AppTheme.ink;
    return Semantics(
      button: true,
      label: _visible
          ? context.l10n.codeLabel(widget.code)
          : context.l10n.showAction,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _visible = !_visible),
        child: Padding(
          // Agrandit la zone tactile sans changer le dessin.
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: _visible ? AppTheme.ink : AppTheme.grey,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.key_rounded, size: 14, color: foreground),
                const SizedBox(width: 6),
                Text(
                  _visible ? widget.code : '••••••',
                  style: AppTheme.section.copyWith(
                    fontSize: 14,
                    letterSpacing: 1,
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
