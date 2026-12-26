import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:showcaseview/showcaseview.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/onboarding_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/utils/error_utils.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../unlock/presentation/providers/unlock_provider.dart';
import '../../../unlock/presentation/screens/unlock_screen.dart';
import '../../domain/entities/surprise.dart';
import '../../domain/entities/surprise_element.dart';
import '../providers/surprise_provider.dart';
import '../widgets/element_tile.dart';
import '../widgets/share_sheet.dart';
import '../widgets/surprise_header.dart';

class SurpriseDetailScreen extends StatefulWidget {
  final Surprise surprise;
  final bool isOwner;
  final bool previewMode;

  const SurpriseDetailScreen({
    super.key,
    required this.surprise,
    this.isOwner = false,
    this.previewMode = false,
  });

  @override
  State<SurpriseDetailScreen> createState() => _SurpriseDetailScreenState();
}

class _SurpriseDetailScreenState extends State<SurpriseDetailScreen> {
  Surprise get surprise => widget.surprise;
  bool get isOwner => widget.isOwner;
  bool get previewMode => widget.previewMode;

  /// Teintes calculées une seule fois, recalculées si la surprise change.
  late SurpriseColors _colors;

  // ── Showcase ──────────────────────────────────────────────────────────────
  final GlobalKey _showcaseKeyElement = GlobalKey();
  final GlobalKey _showcaseKeyUnlock = GlobalKey();
  BuildContext? _showcaseContext;
  bool _onboardingPending = false;

  @override
  void didUpdateWidget(SurpriseDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.surprise.color != widget.surprise.color) {
      _colors = SurpriseColors.fromHex(widget.surprise.color);
    }
  }

  @override
  void initState() {
    super.initState();
    _colors = SurpriseColors.fromHex(surprise.color);
    if (!isOwner && !previewMode) {
      _loadUnlockedCodes();
      _maybeStartOnboarding();
    }
  }

  Future<void> _maybeStartOnboarding() async {
    final isFirst = await OnboardingService.isDetailFirstVisit();
    if (!isFirst || !mounted) return;
    setState(() => _onboardingPending = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _showcaseContext != null) {
        ShowCaseWidget.of(_showcaseContext!)
            .startShowCase([_showcaseKeyElement, _showcaseKeyUnlock]);
      }
    });
  }

  Future<void> _loadUnlockedCodes() async {
    try {
      await context.read<UnlockProvider>().loadCodesForSurprise(surprise.id);
    } catch (_) {
      // Erreur silencieuse : les éléments s'affichent juste tous verrouillés.
    }
  }

  void _openUnlock(BuildContext context, UnlockProvider provider) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => UnlockScreen(provider: provider, surprise: surprise),
      ),
    );
  }

  void _showShareSheet(BuildContext context) {
    showAppSheet<void>(
      context,
      (_) => ShareSheet(
        title: surprise.title,
        shareCode: surprise.shareCode,
        colors: _colors,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isOwner) return _buildOwnerView(context);
    if (previewMode) return _buildPreviewView(context);
    return _buildGuestView();
  }

  // ─── Destinataire ─────────────────────────────────────────────────────────

  Widget _buildGuestView() {
    return ShowCaseWidget(
      onFinish: () {
        setState(() => _onboardingPending = false);
        OnboardingService.markDetailDone();
      },
      builder: (showcaseCtx) {
        _showcaseContext = showcaseCtx;
        return Consumer<UnlockProvider>(
          builder: (context, provider, _) {
            bool unlocked(SurpriseElement e) =>
                provider.isUnlocked(surprise.id, e.unlockCode);

            return _buildPage(
              actions: [
                RoundIconButton(
                  icon: Icons.ios_share_rounded,
                  tooltip: context.l10n.share,
                  onTap: () => _showShareSheet(context),
                ),
                _buildDeleteButton(context),
              ],
              intro: _buildProgress(surprise.elements.where(unlocked).length),
              itemBuilder: (context, index) {
                final element = surprise.elements[index];
                final tile = ElementTile(
                  element: element,
                  isUnlocked: unlocked(element),
                  emoji: surprise.emoji,
                  colors: _colors,
                  onGameSolved:
                      (element.type.isGame && element.solveCode.isNotEmpty)
                      ? () => provider.tryUnlock(surprise.id, element.solveCode)
                      : null,
                );
                if (index == 0 && _onboardingPending) {
                  return Showcase(
                    key: _showcaseKeyElement,
                    description: 'Chaque élément est verrouillé par un code secret. 🔒\nTu dois entrer le bon code pour révéler son contenu !',
                    child: tile,
                  );
                }
                return tile;
              },
              bottom: [
                Expanded(
                  child: Showcase(
                    key: _showcaseKeyUnlock,
                    description: context.l10n.onboardingUnlockHint(
                      OnboardingService.firstElementCode(
                        Localizations.localeOf(context),
                      ),
                    ),
                    child: AppButton(
                      label: context.l10n.enterCode,
                      icon: Icons.key_rounded,
                      background: AppTheme.white,
                      foreground: AppTheme.ink,
                      onTap: () => _openUnlock(context, provider),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ─── Mise en page commune ─────────────────────────────────────────────────

  Widget _buildPage({
    required List<Widget> actions,
    required Widget intro,
    required IndexedWidgetBuilder itemBuilder,
    required List<Widget> bottom,
  }) {
    return ColorPage(
      color: _colors.base,
      bottomBar: BottomActions(color: _colors.base, children: bottom),
      body: CustomScrollView(
        slivers: [
          SurpriseHeader(
            surprise: surprise,
            colors: _colors,
            leading: const RoundBackButton(),
            actions: actions,
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: intro,
            ),
          ),
          SliverList.builder(
            itemCount: surprise.elements.length,
            itemBuilder: itemBuilder,
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
        ],
      ),
    );
  }

  Widget _buildProgress(int unlocked) {
    final total = surprise.elements.length;
    final style = AppTheme.body.copyWith(color: _colors.on, height: 1.3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: Text(surprise.subtitle, style: style)),
            const SizedBox(width: 12),
            Text(
              '$unlocked / $total',
              semanticsLabel: context.l10n.revealedCount(unlocked, total),
              style: style.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SegmentedProgress(
          value: unlocked,
          total: total,
          on: _colors.on,
          off: _colors.dark,
        ),
      ],
    );
  }

  Widget _buildNotice(String text) => Text(
    text,
    style: AppTheme.body.copyWith(
      fontSize: 15,
      height: 1.35,
      color: _colors.on,
    ),
  );

  Widget _buildDeleteButton(BuildContext context) => RoundIconButton(
    icon: Icons.delete_outline_rounded,
    tooltip: isOwner ? context.l10n.delete : context.l10n.remove,
    foreground: AppTheme.danger,
    onTap: () => _confirmDelete(context),
  );

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l10n.deleteDialogTitle),
        content: Text(
          isOwner ? ctx.l10n.deleteOwnerContent : ctx.l10n.deleteGuestContent,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
            child: Text(isOwner ? ctx.l10n.delete : ctx.l10n.remove),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await context.read<SurpriseProvider>().deleteSurprise(
        surpriseId: surprise.id,
        shareCode: surprise.shareCode,
        isOwner: isOwner,
        elementIds: surprise.elements.map((e) => e.id).toList(),
      );
      if (context.mounted) context.pop(); // retour à l'accueil
    } catch (e) {
      if (context.mounted) {
        showAppMessage(context, errorMessage(e, context));
      }
    }
  }

  Future<void> _openEdit(BuildContext context) async {
    final updated = await context.push<bool>(
      '/surprise/${surprise.id}/edit',
      extra: surprise,
    );
    // Si des modifs ont été sauvegardées, on récupère la version fraîche
    // depuis le provider et on remplace l'écran courant.
    if (updated == true && context.mounted) {
      final provider = context.read<SurpriseProvider>();
      final fresh = provider.surprises
          .where((s) => s.id == surprise.id)
          .firstOrNull;
      if (fresh != null && context.mounted) {
        context.pushReplacement(
          '/surprise/${fresh.id}',
          extra: SurpriseRouteArgs(surprise: fresh, isOwner: true),
        );
      }
    }
  }

  // ─── Créateur ─────────────────────────────────────────────────────────────

  Widget _buildOwnerView(BuildContext context) {
    return _buildPage(
      actions: [
        RoundIconButton(
          icon: Icons.edit_outlined,
          tooltip: context.l10n.editSurprise,
          onTap: () => _openEdit(context),
        ),
        _buildDeleteButton(context),
      ],
      intro: _buildNotice(context.l10n.ownerBanner),
      itemBuilder: (_, index) => ElementTile(
        element: surprise.elements[index],
        isUnlocked: true,
        ownerMode: true,
        emoji: surprise.emoji,
        colors: _colors,
      ),
      bottom: [
        SizedBox(
          width: 56,
          child: Tooltip(
            message: context.l10n.preview,
            child: FilledButton(
              onPressed: () => context.push(
                '/surprise/${surprise.id}/preview',
                extra: surprise,
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _colors.dark,
                foregroundColor: _colors.onDark,
                padding: EdgeInsets.zero,
                minimumSize: const Size.square(56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusButton),
                ),
              ),
              child: Icon(
                Icons.visibility_outlined,
                semanticLabel: context.l10n.preview,
              ),
            ),
          ),
        ),
        Expanded(
          child: AppButton(
            label: context.l10n.shareWithCode(surprise.shareCode),
            icon: Icons.ios_share_rounded,
            background: AppTheme.white,
            foreground: AppTheme.ink,
            onTap: () => _showShareSheet(context),
          ),
        ),
      ],
    );
  }

  // ─── Aperçu ───────────────────────────────────────────────────────────────

  Widget _buildPreviewView(BuildContext context) {
    return _buildPage(
      actions: const [],
      intro: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          _buildNotice(context.l10n.previewBanner),
          _buildProgress(surprise.elements.length),
        ],
      ),
      itemBuilder: (_, index) => ElementTile(
        element: surprise.elements[index],
        isUnlocked: true,
        emoji: surprise.emoji,
        colors: _colors,
      ),
      bottom: [
        Expanded(
          child: AppButton(
            label: context.l10n.exitPreview,
            icon: Icons.visibility_off_outlined,
            background: AppTheme.white,
            foreground: AppTheme.ink,
            onTap: () => context.pop(),
          ),
        ),
      ],
    );
  }
}
