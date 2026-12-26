import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:showcaseview/showcaseview.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/premium/paywall_screen.dart';
import '../../../../core/premium/premium_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/onboarding_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../../core/widgets/emoji_art.dart';
import '../../../unlock/presentation/providers/unlock_provider.dart';
import '../../domain/entities/surprise.dart';
import '../providers/surprise_provider.dart';
import '../widgets/surprise_card.dart';
import 'join_surprise_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _lastHandledJoinCode;

  // ── Showcase keys ─────────────────────────────────────────────────────────
  final GlobalKey _showcaseKeyCard = GlobalKey();
  final GlobalKey _showcaseKeyJoin = GlobalKey();
  final GlobalKey _showcaseKeyCreate = GlobalKey();

  bool _onboardingPending = false;

  // Contexte capturé depuis l'intérieur du ShowCaseWidget.builder.
  BuildContext? _showcaseContext;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final surpriseProvider = context.read<SurpriseProvider>();
      surpriseProvider.addListener(_onSurprisesChanged);
      _loadUnlockCodesForJoined();
      await _maybeStartOnboarding();
    });
  }

  Future<void> _maybeStartOnboarding() async {
    final isFirst = await OnboardingService.isFirstLaunch();
    if (!isFirst || !mounted) return;

    final locale = Localizations.localeOf(context);
    final code = OnboardingService.onboardingCode(locale);
    final provider = context.read<SurpriseProvider>();

    // Rejoint silencieusement la surprise d'onboarding.
    await provider.joinByShareCode(code);

    if (!mounted) return;
    setState(() => _onboardingPending = true);

    // Lance le tour dès que les widgets sont rendus.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _showcaseContext != null) {
        ShowCaseWidget.of(_showcaseContext!).startShowCase([
          _showcaseKeyCard,
          _showcaseKeyJoin,
          _showcaseKeyCreate,
        ]);
      }
    });
  }

  @override
  void dispose() {
    try {
      context.read<SurpriseProvider>().removeListener(_onSurprisesChanged);
    } catch (_) {}
    super.dispose();
  }

  void _onSurprisesChanged() => _loadUnlockCodesForJoined();

  void _loadUnlockCodesForJoined() {
    if (!mounted) return;
    final surprises = context.read<SurpriseProvider>().joinedSurprises;
    final unlock = context.read<UnlockProvider>();
    for (final s in surprises) {
      unlock.loadCodesForSurprise(s.id);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final joinCode = GoRouterState.of(context).uri.queryParameters['joinCode'];
    if (joinCode != null && joinCode != _lastHandledJoinCode) {
      _lastHandledJoinCode = joinCode;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openJoinScreen(initialCode: joinCode);
      });
    }
  }

  void _openJoinScreen({String? initialCode}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => JoinSurpriseScreen(
          initialCode: initialCode,
          onJoin: (code) async {
            final provider = context.read<SurpriseProvider>();
            final surprise = await provider.joinByShareCode(code);
            if (!context.mounted) return false;
            if (surprise == null) return false;
            // ignore: use_build_context_synchronously
            Navigator.pop(context);
            // ignore: use_build_context_synchronously
            context.push(
              '/surprise/${surprise.id}',
              extra: SurpriseRouteArgs(surprise: surprise),
            );
            return true;
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ShowCaseWidget(
      onFinish: () {
        setState(() => _onboardingPending = false);
        OnboardingService.markDone();
      },
      builder: (showcaseCtx) {
        _showcaseContext = showcaseCtx;
        return ColorPage(
          color: AppTheme.white,
          bottomBar: _buildBottomBar(showcaseCtx),
          body: SafeArea(
            bottom: false,
            child: Consumer<SurpriseProvider>(
              builder: (context, provider, _) => RefreshIndicator(
                onRefresh: provider.load,
                color: AppTheme.ink,
                backgroundColor: AppTheme.white,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(child: _buildHeader(context)),
                    ..._buildContent(context, provider),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildContent(BuildContext context, SurpriseProvider provider) {
    if (provider.isLoading) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
        ),
      ];
    }
    if (provider.error != null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _buildError(context, provider),
        ),
      ];
    }
    if (provider.surprises.isEmpty) {
      return const [
        SliverFillRemaining(hasScrollBody: false, child: _EmptyHome()),
      ];
    }
    final created = provider.createdSurprises;
    final joined = provider.joinedSurprises;
    return [
      if (created.isNotEmpty) ...[
        _buildSectionTitle(context.l10n.myCreations),
        SliverList.builder(
          itemCount: created.length,
          itemBuilder: (context, index) => _buildCard(created[index], true),
        ),
      ],
      if (joined.isNotEmpty) ...[
        _buildSectionTitle(context.l10n.joinedSurprises),
        SliverList.builder(
          itemCount: joined.length,
          itemBuilder: (context, index) {
            final card = _buildCard(joined[index], false);
            // Attache le showcase uniquement à la première carte rejointe.
            if (index == 0 && _onboardingPending) {
              return Showcase(
                key: _showcaseKeyCard,
                description: 'Voilà ta surprise de bienvenue ! 🎉\nAppuie dessus pour l\'explorer et découvrir comment Surprise Me fonctionne.',
                child: card,
              );
            }
            return card;
          },
        ),
      ],
      const SliverToBoxAdapter(child: SizedBox(height: 12)),
    ];
  }

  Widget _buildCard(Surprise surprise, bool isOwner) {
    return SurpriseCard(
      surprise: surprise,
      isOwner: isOwner,
      onTap: () => context.push(
        '/surprise/${surprise.id}',
        extra: SurpriseRouteArgs(surprise: surprise, isOwner: isOwner),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Expanded(child: PageTitle(context.l10n.yourSurprises)),
          const SizedBox(width: 12),
          RoundIconButton.grey(
            icon: Icons.settings_outlined,
            tooltip: context.l10n.settings,
            onTap: () => context.push('/settings'),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String text) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Text(text, style: AppTheme.section),
      ),
    );
  }

  Widget _buildError(BuildContext context, SurpriseProvider provider) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.wifi_off_rounded, size: 44),
          const SizedBox(height: 16),
          Text(
            context.l10n.loadError,
            style: AppTheme.title.copyWith(fontSize: 24),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          AppButton(
            label: context.l10n.retry,
            icon: Icons.refresh_rounded,
            onTap: provider.load,
          ),
        ],
      ),
    );
  }

  Future<void> _onCreateTap(BuildContext context) async {
    final premium = context.read<PremiumProvider>();
    final surprises = context.read<SurpriseProvider>();
    if (!premium.isPremium && surprises.createdSurprises.isNotEmpty) {
      await PaywallScreen.show(context);
      return;
    }
    if (context.mounted) context.push('/create');
  }

  Widget _buildBottomBar(BuildContext context) {
    return BottomActions(
      color: AppTheme.white,
      children: [
        Expanded(
          child: Showcase(
            key: _showcaseKeyJoin,
            description: 'Tu as reçu un code de partage ?\nUtilise ce bouton pour rejoindre la surprise d\'un proche. 🔗',
            child: AppButton.secondary(
              label: context.l10n.join,
              icon: Icons.login_rounded,
              onTap: _openJoinScreen,
            ),
          ),
        ),
        Expanded(
          child: Showcase(
            key: _showcaseKeyCreate,
            description: 'Prêt à créer ta propre surprise ?\nAppuie ici pour commencer ! 🎁',
            child: AppButton(
              label: context.l10n.create,
              icon: Icons.add_rounded,
              onTap: () => _onCreateTap(context),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Accueil vide ─────────────────────────────────────────────────────────────

class _EmptyHome extends StatelessWidget {
  const _EmptyHome();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const FittedBox(child: _EmojiTiles()),
          const SizedBox(height: 36),
          Text(
            context.l10n.noSurpriseYet,
            style: AppTheme.title,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            context.l10n.noSurpriseHint.replaceAll('\n', ' '),
            style: AppTheme.body.copyWith(color: AppTheme.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Quatre tuiles pour quatre occasions : voyage, anniversaire, naissance,
/// mariage.
class _EmojiTiles extends StatelessWidget {
  const _EmojiTiles();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 330,
      height: 340,
      child: Stack(
        children: [
          _tile('🏖️', 0, left: 32, top: 30, degrees: -14),
          _tile('🎂', 1, left: 186, top: 6, degrees: 10),
          _tile('🍼', 2, left: 6, top: 182, degrees: 8),
          _tile('💍', 3, left: 156, top: 170, degrees: -9),
        ],
      ),
    );
  }

  Widget _tile(
    String emoji,
    int color, {
    required double left,
    required double top,
    required double degrees,
  }) {
    return Positioned(
      left: left,
      top: top,
      child: Transform.rotate(
        angle: degrees * math.pi / 180,
        child: Container(
          width: 140,
          height: 140,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ColorUtils.fromHex(ColorUtils.palette[color]),
            borderRadius: BorderRadius.circular(34),
          ),
          child: GiantEmoji(emoji, size: 96, degrees: 0),
        ),
      ),
    );
  }
}
