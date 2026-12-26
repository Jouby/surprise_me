import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/utils/text_formatters.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../../core/widgets/code_entry_layout.dart';
import '../../../../core/widgets/emoji_art.dart';
import '../../../surprise/domain/entities/surprise.dart';
import '../../../surprise/domain/entities/surprise_element.dart';
import '../../../surprise/presentation/widgets/element_tile.dart';
import '../../../surprise/presentation/widgets/element_type_ui.dart';
import '../providers/unlock_provider.dart';

/// Saisie d'un code de déverrouillage. Quand le code est bon, le papier à
/// motif se retire et découvre l'élément.
class UnlockScreen extends StatefulWidget {
  final UnlockProvider provider;
  final Surprise surprise;

  const UnlockScreen({
    super.key,
    required this.provider,
    required this.surprise,
  });

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen>
    with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  late final AnimationController _reveal;
  late final SurpriseColors _colors;
  bool _loading = false;
  String? _error;

  /// Éléments ouverts par le code accepté (plusieurs peuvent le partager).
  List<SurpriseElement> _opened = const [];

  @override
  void initState() {
    super.initState();
    _colors = SurpriseColors.fromHex(widget.surprise.color);
    _reveal = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _reveal.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _controller.text.trim().toUpperCase();
    if (code.isEmpty || _loading) return;

    // Vérifie que le code correspond à un élément avant de sauvegarder.
    final matches = widget.surprise.elements
        .where((e) => e.unlockCode.toUpperCase() == code)
        .toList();

    setState(() {
      _loading = true;
      _error = null;
    });
    final ok =
        matches.isNotEmpty &&
        await widget.provider.tryUnlock(widget.surprise.id, code);
    if (!mounted) return;

    if (!ok) {
      HapticFeedback.heavyImpact();
      setState(() {
        _loading = false;
        _error = context.l10n.invalidCode;
      });
      return;
    }

    HapticFeedback.mediumImpact();
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = false;
      _opened = matches;
    });
    if (MediaQuery.disableAnimationsOf(context)) {
      _reveal.value = 1;
    } else {
      // Laisse le clavier se replier avant de découvrir la carte.
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (mounted) _reveal.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return ColorPage(
      color: _colors.base,
      body: CodeEntryLayout(
        background: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            padding.top + 64,
            16,
            AppTheme.radiusPanel + 16,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusBlock),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_opened.isNotEmpty) _buildContent(),
                AnimatedBuilder(
                  animation: _reveal,
                  builder: (context, child) => ClipPath(
                    clipper: _CircleClipper(
                      1 - Curves.easeInOutCubic.transform(_reveal.value),
                    ),
                    child: child,
                  ),
                  child: _buildCover(),
                ),
              ],
            ),
          ),
        ),
        panel: AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: _opened.isEmpty ? _buildForm() : _buildDone(),
        ),
      ),
    );
  }

  Widget _buildCover() {
    return ColoredBox(
      color: _colors.dark,
      child: Stack(
        fit: StackFit.expand,
        children: [
          EmojiMotif(widget.surprise.emoji, size: 44, gap: 74),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Container(
                  width: 92,
                  height: 92,
                  decoration: const BoxDecoration(
                    color: AppTheme.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.lock_outline_rounded, size: 36),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return ColoredBox(
      color: AppTheme.white,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 24,
            children: [
              for (final element in _opened)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ElementHeading(element, color: _colors.text),
                    const SizedBox(height: 10),
                    // Un jeu ne dévoile pas sa solution : il reste à jouer.
                    if (element.type.isGame)
                      Text(element.type.label(context), style: AppTheme.title)
                    else if (element.hasImageContent)
                      RemotePicture(element.content)
                    else
                      Text(
                        element.content,
                        style: AppTheme.title.copyWith(height: 1.2),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.enterYourCode, style: AppTheme.title),
        const SizedBox(height: 8),
        Text(
          context.l10n.codeUnlocksElement,
          style: AppTheme.body.copyWith(color: AppTheme.muted),
        ),
        const SizedBox(height: 18),
        CodeInput(
          controller: _controller,
          accent: _colors.text,
          label: context.l10n.enterYourCode,
          formatters: [
            RemoveAccentsFormatter(),
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
            UpperCaseTextFormatter(),
          ],
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: _submit,
        ),
        if (_error != null) ...[const SizedBox(height: 12), ErrorNote(_error!)],
        const SizedBox(height: 16),
        AppButton(
          label: context.l10n.reveal,
          background: _colors.base,
          foreground: _colors.on,
          loading: _loading,
          onTap: _submit,
        ),
      ],
    );
  }

  Widget _buildDone() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(context.l10n.revealedTitle, style: AppTheme.title),
        ),
        const SizedBox(height: 18),
        AppButton(
          label: context.l10n.scratchBackToSurprise,
          onTap: () => Navigator.pop(context),
        ),
      ],
    );
  }
}

/// Cercle centré qui couvre tout à 1 et disparaît à 0.
class _CircleClipper extends CustomClipper<Path> {
  final double fraction;

  const _CircleClipper(this.fraction);

  @override
  Path getClip(Size size) {
    final diagonal = math.sqrt(
      size.width * size.width + size.height * size.height,
    );
    return Path()..addOval(
      Rect.fromCircle(
        center: size.center(Offset.zero),
        radius: diagonal / 2 * fraction,
      ),
    );
  }

  @override
  bool shouldReclip(_CircleClipper old) => old.fraction != fraction;
}
