import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../utils/color_utils.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_layout.dart';
import '../widgets/emoji_art.dart';
import '../utils/error_utils.dart';
import 'premium_provider.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  static Future<bool> show(BuildContext context) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const PaywallScreen(),
      ),
    );
    return result ?? false;
  }

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  bool _loading = false;
  bool _restoring = false;
  String? _error;

  Future<void> _purchase() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final success = await context.read<PremiumProvider>().purchase();
      if (!mounted) return;
      if (success) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = '${errorMessage(e, context)}\n(${_diagnostic(e)})',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Code de diagnostic court affiché sous le message générique, y compris
  /// en release, pour pouvoir identifier la cause d'un échec d'achat
  /// depuis un build TestFlight / Play sans console.
  String _diagnostic(Object e) {
    if (e is PlatformException) {
      final code = PurchasesErrorHelper.getErrorCode(e).name;
      final details = e.details;
      final underlying = details is Map
          ? details['underlyingErrorMessage'] ?? details['readableErrorCode']
          : null;
      return [
        code,
        e.message,
        underlying,
      ].whereType<Object>().where((s) => s.toString().isNotEmpty).join(' · ');
    }
    if (e is StateError) return e.message;
    return e.runtimeType.toString();
  }

  Future<void> _restore() async {
    setState(() {
      _restoring = true;
      _error = null;
    });
    try {
      final success = await context.read<PremiumProvider>().restore();
      if (!mounted) return;
      if (success) {
        Navigator.pop(context, true);
      } else {
        setState(() => _error = context.l10n.premiumRestoreNotFound);
      }
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e, context));
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  static const _tiles = ['🏖️', '🎂', '🍼', '💍', '🎁', '🎓'];

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return ColorPage(
      color: AppTheme.white,
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                children: [
                  _buildMosaic(padding.top),
                  Expanded(
                    child: Transform.translate(
                      offset: const Offset(0, -AppTheme.radiusPanel),
                      child: WhitePanel(
                        padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
                        child: _buildOffer(),
                      ),
                    ),
                  ),
                  SizedBox(height: math.max(0, padding.bottom - 16)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMosaic(double top) {
    Widget tile(int i) => Expanded(
      child: Container(
        height: 156 + (i < 3 ? top / 2 : AppTheme.radiusPanel),
        padding: EdgeInsets.only(
          top: i < 3 ? top / 2 : 0,
          bottom: i < 3 ? 0 : AppTheme.radiusPanel,
        ),
        color: ColorUtils.fromHex(ColorUtils.palette[i]),
        alignment: Alignment.center,
        child: FittedBox(child: GiantEmoji(_tiles[i], size: 112, degrees: 0)),
      ),
    );
    return Stack(
      children: [
        Column(
          children: [
            Row(children: [tile(0), tile(1), tile(2)]),
            Row(children: [tile(3), tile(4), tile(5)]),
          ],
        ),
        Positioned(
          top: top + 8,
          left: 16,
          child: const RoundBackButton(close: true),
        ),
      ],
    );
  }

  Widget _buildOffer() {
    final price = context.watch<PremiumProvider>().priceString;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.premiumTitle,
          style: AppTheme.display.copyWith(fontSize: 34),
        ),
        const SizedBox(height: 22),
        _Perk(
          icon: Icons.all_inclusive_rounded,
          text: context.l10n.premiumPerkUnlimited,
        ),
        const SizedBox(height: 14),
        _Perk(
          icon: Icons.sports_esports_outlined,
          text: context.l10n.premiumPerkGames,
        ),
        const SizedBox(height: 14),
        _Perk(
          icon: Icons.shopping_bag_outlined,
          text: context.l10n.premiumPerkOneTime,
        ),
        const SizedBox(height: 24),
        const Spacer(),
        if (_error != null) ...[ErrorNote(_error!), const SizedBox(height: 16)],
        AppButton(
          label: price != null
              ? '${context.l10n.premiumBuy} · $price'
              : context.l10n.premiumBuy,
          loading: _loading,
          onTap: _purchase,
        ),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            onPressed: _restoring ? null : _restore,
            child: _restoring
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    context.l10n.premiumRestore,
                    style: const TextStyle(
                      decoration: TextDecoration.underline,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _Perk extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Perk({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(
            color: AppTheme.grey,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(child: Text(text, style: AppTheme.section)),
      ],
    );
  }
}
