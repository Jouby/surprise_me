import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/premium/premium_provider.dart';
import '../../../../core/services/onboarding_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../surprise/presentation/providers/surprise_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _userToken;
  String? _appVersion;
  String? _buildNumber;
  bool _loading = true;
  bool _clearingData = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final provider = context.read<SurpriseProvider>();

    final results = await Future.wait([
      provider.getUserToken(),
      PackageInfo.fromPlatform(),
    ]);

    if (mounted) {
      final info = results[1] as PackageInfo;
      setState(() {
        _userToken = results[0] as String?;
        _appVersion = info.version;
        _buildNumber = info.buildNumber;
        _loading = false;
      });
    }
  }

  Future<void> _clearLocalData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l10n.clearLocalDataTitle),
        content: Text(ctx.l10n.clearLocalDataContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              ctx.l10n.clearLocalDataConfirm,
              style: const TextStyle(color: AppTheme.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _clearingData = true);
    await context.read<SurpriseProvider>().clearAllData();
    if (mounted) {
      setState(() => _clearingData = false);
      showAppMessage(context, context.l10n.clearLocalDataDone);
    }
  }

  void _copyToken() {
    if (_userToken == null) return;
    Clipboard.setData(ClipboardData(text: _userToken!));
    showAppMessage(context, context.l10n.tokenCopied);
  }

  @override
  Widget build(BuildContext context) {
    return ColorPage(
      color: AppTheme.white,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            24 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: RoundBackButton(grey: true),
            ),
            const SizedBox(height: 20),
            PageTitle(context.l10n.settings),
            const SizedBox(height: 20),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              _SettingsCard(
                title: context.l10n.creatorTokens,
                hint: context.l10n.creatorTokensHint,
                child: _TokenField(token: _userToken, onCopy: _copyToken),
              ),
              const SizedBox(height: 14),
              _SettingsCard(
                title: context.l10n.localData,
                hint: context.l10n.clearLocalDataHint,
                child: AppButton(
                  label: context.l10n.clearLocalDataButton,
                  icon: Icons.delete_outline_rounded,
                  background: AppTheme.white,
                  foreground: AppTheme.danger,
                  loading: _clearingData,
                  onTap: _clearLocalData,
                ),
              ),
              if (kDebugMode) ...[const SizedBox(height: 14), _buildDebug()],
              if (_appVersion != null) ...[
                const SizedBox(height: 20),
                Text(
                  'v$_appVersion (build $_buildNumber)',
                  textAlign: TextAlign.center,
                  style: AppTheme.hint,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  /// Outils visibles uniquement en mode debug.
  Widget _buildDebug() {
    final premium = context.watch<PremiumProvider>();
    return _SettingsCard(
      title: 'Debug',
      hint: 'Visible uniquement en mode debug.',
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Mode Premium', style: AppTheme.section),
              ),
              Switch(
                value: premium.isPremium,
                onChanged: premium.debugSetPremium,
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppButton(
            label: 'Réinitialiser l\'onboarding',
            icon: Icons.replay_rounded,
            background: AppTheme.white,
            foreground: AppTheme.ink,
            onTap: () async {
              await OnboardingService.reset();
              if (mounted) showAppMessage(context, 'Onboarding réinitialisé');
            },
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final String title;
  final String hint;
  final Widget child;

  const _SettingsCard({
    required this.title,
    required this.hint,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: AppTheme.grey,
        borderRadius: BorderRadius.circular(AppTheme.radiusBlock),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTheme.section.copyWith(fontSize: 20)),
          const SizedBox(height: 6),
          Text(hint, style: AppTheme.hint.copyWith(fontSize: 15)),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

// ─── Token créateur ───────────────────────────────────────────────────────────

class _TokenField extends StatefulWidget {
  final String? token;
  final VoidCallback onCopy;

  const _TokenField({required this.token, required this.onCopy});

  @override
  State<_TokenField> createState() => _TokenFieldState();
}

class _TokenFieldState extends State<_TokenField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final token = widget.token;
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusField),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              token == null
                  ? '—'
                  : _visible
                  ? token
                  : '••••••••••••',
              style: AppTheme.section.copyWith(
                fontSize: 15,
                letterSpacing: _visible ? 0 : 2,
              ),
            ),
          ),
          if (token != null) ...[
            IconButton(
              onPressed: () => setState(() => _visible = !_visible),
              icon: Icon(
                _visible
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 22,
              ),
              tooltip: _visible
                  ? context.l10n.hideAction
                  : context.l10n.showAction,
            ),
            IconButton(
              onPressed: widget.onCopy,
              icon: const Icon(Icons.copy_rounded, size: 20),
              tooltip: context.l10n.copy,
            ),
          ],
        ],
      ),
    );
  }
}
