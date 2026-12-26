import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';

const _emojis = [
  // emojiParties
  '🎉 🎊 🎈 🥳 🎁 🎀 🎂 🍾 🥂 🎆 🎇 ✨',
  // emojiFamily
  '🍼 👶 🐣 🧸 🎓 🏡 🎄 🎅 🐶 🐱 🥇 🚀',
  // emojiTravel
  '✈️ 🏖️ 🏝️ 🏔️ 🗺️ 🚢 🚂 🏕️ 🌅 🌍 🗼 🎡',
  // emojiMusic
  '🎵 🎶 🎸 🎹 🎺 🎻 🥁 🎤 🎧 🎼 🎙️ 🪗',
  // emojiFood
  '🍽️ 🍷 🥐 🍣 🥗 🍰 🧁 🫶 🍫 ☕ 🍕 🥩',
  // emojiActivities
  '🎭 🎨 🎬 🎮 ⚽ 🎾 🏊 🧗 🎯 🏇 🎠 🎪',
  // emojiNature
  '🌸 🌻 🌙 ⭐ 🌈 🦋 🌿 🌊 🍀 🦚 🌺 🐬',
  // emojiLove
  '❤️ 💌 💐 💍 🥰 😍 💑 👫 🫂 💕 🌹 💝',
];

/// Choix de l'emoji d'une surprise, par thème.
class EmojiPickerSheet extends StatelessWidget {
  final String selected;
  final SurpriseColors colors;
  final ValueChanged<String> onSelected;

  const EmojiPickerSheet({
    super.key,
    required this.selected,
    required this.colors,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final titles = [
      l.emojiParties,
      l.emojiFamily,
      l.emojiTravel,
      l.emojiMusic,
      l.emojiFood,
      l.emojiActivities,
      l.emojiNature,
      l.emojiLove,
    ];
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.7,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            sliver: SliverToBoxAdapter(
              child: Text(l.chooseEmoji, style: AppTheme.title),
            ),
          ),
          for (final (i, line) in _emojis.indexed) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              sliver: SliverToBoxAdapter(
                child: Text(titles[i], style: AppTheme.section),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid.count(
                crossAxisCount: 6,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                children: [
                  for (final emoji in line.split(' '))
                    _buildEmoji(context, emoji),
                ],
              ),
            ),
          ],
          SliverToBoxAdapter(
            child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
          ),
        ],
      ),
    );
  }

  Widget _buildEmoji(BuildContext context, String emoji) {
    final isSelected = emoji == selected;
    return Semantics(
      selected: isSelected,
      button: true,
      child: Material(
        color: isSelected ? colors.base : AppTheme.grey,
        borderRadius: BorderRadius.circular(AppTheme.radiusField),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            onSelected(emoji);
            Navigator.pop(context);
          },
          child: Center(
            child: Text(
              emoji,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(fontSize: 28),
            ),
          ),
        ),
      ),
    );
  }
}
