import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/surprise/domain/entities/surprise.dart';
import '../../features/surprise/domain/entities/surprise_element.dart';
import '../../features/surprise/presentation/screens/create_surprise_screen.dart';
import '../../features/surprise/presentation/screens/edit_surprise_screen.dart';
import '../../features/surprise/presentation/screens/home_screen.dart';
import '../../features/surprise/presentation/screens/surprise_detail_screen.dart';
import '../../features/motus_game/presentation/screens/motus_game_screen.dart';
import '../../features/scratch_game/presentation/screens/scratch_game_screen.dart';
import '../../features/code_game/presentation/screens/code_game_screen.dart';
import '../../features/puzzle_game/presentation/screens/puzzle_game_screen.dart';
import '../../features/word_game/presentation/screens/word_game_screen.dart';

// ─── Args ─────────────────────────────────────────────────────────────────────

/// Paramètres passés via [GoRouter.extra] pour les routes de détail.
class SurpriseRouteArgs {
  final Surprise surprise;
  final bool isOwner;

  const SurpriseRouteArgs({required this.surprise, this.isOwner = false});
}

/// Paramètres passés via [GoRouter.extra] pour la route d'un jeu.
class GameRouteArgs {
  final ElementType type;

  /// Mot, code, message ou URL d'image selon le jeu.
  final String content;
  final String emoji;
  final Color themeColor;

  const GameRouteArgs({
    required this.type,
    required this.content,
    required this.emoji,
    required this.themeColor,
  });
}

// ─── Router ───────────────────────────────────────────────────────────────────

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomeScreen(),
      routes: [
        GoRoute(
          path: 'create',
          builder: (context, state) => const CreateSurpriseScreen(),
        ),
        GoRoute(
          path: 'settings',
          builder: (context, state) => const SettingsScreen(),
        ),
        GoRoute(
          path: 'surprise/:id',
          builder: (context, state) {
            final args = state.extra as SurpriseRouteArgs;
            return SurpriseDetailScreen(
              surprise: args.surprise,
              isOwner: args.isOwner,
            );
          },
          routes: [
            GoRoute(
              path: 'edit',
              builder: (context, state) =>
                  EditSurpriseScreen(surprise: state.extra as Surprise),
            ),
            GoRoute(
              path: 'preview',
              builder: (context, state) => SurpriseDetailScreen(
                surprise: state.extra as Surprise,
                previewMode: true,
              ),
            ),
          ],
        ),
      ],
    ),

    // Jeux plein écran. Chaque écran retourne `true` quand le jeu est résolu.
    GoRoute(
      path: '/game',
      builder: (context, state) {
        final args = state.extra as GameRouteArgs;
        final color = args.themeColor;
        return switch (args.type) {
          ElementType.motusGame => MotusGameScreen(
            word: args.content,
            themeColor: color,
          ),
          ElementType.codeGame => CodeGameScreen(
            code: args.content,
            themeColor: color,
          ),
          ElementType.wordGame => WordGameScreen(
            word: args.content,
            themeColor: color,
          ),
          ElementType.puzzle => PuzzleGameScreen(
            imageUrl: args.content,
            themeColor: color,
          ),
          ElementType.scratchGame => ScratchGameScreen(
            content: args.content,
            emoji: args.emoji,
            themeColor: color,
          ),
          ElementType.text ||
          ElementType.image ||
          ElementType.date ||
          ElementType.location => throw ArgumentError.value(args.type, 'type'),
        };
      },
    ),

    // Deep link : surpriseme://join/CODE ou https://.../join/CODE
    // Redirigé vers /  avec le code en query param → HomeScreen ouvre la sheet.
    GoRoute(
      path: '/join/:code',
      redirect: (context, state) {
        final code = state.pathParameters['code']!;
        return '/?joinCode=$code';
      },
    ),
  ],
);
