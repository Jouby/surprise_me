import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../../core/widgets/emoji_art.dart';
import '../../domain/entities/element_draft.dart';
import '../../domain/entities/surprise_element.dart';
import '../screens/element_form_screen.dart';
import 'element_type_ui.dart';
import 'emoji_picker_sheet.dart';

/// Brouillon d'une surprise en cours de création ou de modification.
class SurpriseDraft {
  final TextEditingController title;
  final TextEditingController subtitle;
  final List<ElementDraft> elements;
  String emoji;
  String color;

  SurpriseDraft({
    this.emoji = '🎁',
    this.color = ColorUtils.defaultHex,
    String title = '',
    String subtitle = '',
    List<ElementDraft>? elements,
  }) : title = TextEditingController(text: title),
       subtitle = TextEditingController(text: subtitle),
       elements = elements ?? [];

  void dispose() {
    title.dispose();
    subtitle.dispose();
  }
}

/// Éditeur commun à la création et à la modification : la page prend tout de
/// suite la couleur et l'emoji choisis.
class SurpriseEditor extends StatefulWidget {
  final SurpriseDraft draft;
  final bool saving;
  final String saveLabel;

  /// Appelé une fois le brouillon complet et valide.
  final VoidCallback onSave;

  /// Signale les éléments ajoutés depuis la dernière sauvegarde.
  final bool markNewElements;

  const SurpriseEditor({
    super.key,
    required this.draft,
    required this.saving,
    required this.saveLabel,
    required this.onSave,
    this.markNewElements = false,
  });

  @override
  State<SurpriseEditor> createState() => _SurpriseEditorState();
}

class _SurpriseEditorState extends State<SurpriseEditor> {
  final _scroll = ScrollController();
  bool _titleMissing = false;

  /// Couleur d'origine, proposée en plus de la palette si elle n'y est pas.
  late final String _initialColor = _draft.color.toUpperCase();

  SurpriseDraft get _draft => widget.draft;

  @override
  void initState() {
    super.initState();
    _draft.title.addListener(_onTitleChanged);
  }

  @override
  void dispose() {
    _draft.title.removeListener(_onTitleChanged);
    _scroll.dispose();
    super.dispose();
  }

  void _onTitleChanged() {
    if (_titleMissing && _draft.title.text.trim().isNotEmpty) {
      setState(() => _titleMissing = false);
    }
  }

  void _trySave() {
    if (_draft.title.text.trim().isEmpty) {
      setState(() => _titleMissing = true);
      _scroll.jumpTo(0);
      return;
    }
    if (_draft.elements.isEmpty) {
      showAppMessage(context, context.l10n.addAtLeastOneElement);
      return;
    }
    if (_draft.elements.any((e) => !e.isValid)) {
      showAppMessage(context, context.l10n.completeAllElements);
      return;
    }
    widget.onSave();
  }

  void _openElement({int? index}) {
    final elements = _draft.elements;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => ElementFormScreen(
          initial: index == null ? null : elements[index],
          colors: SurpriseColors.fromHex(_draft.color),
          onConfirm: (element) => setState(() {
            if (index == null) {
              elements.add(element);
            } else {
              elements[index] = element;
            }
          }),
        ),
      ),
    );
  }

  void _duplicate(int index) {
    final source = _draft.elements[index];
    setState(
      () => _draft.elements.insert(
        index + 1,
        // Sans id ni code récompense : c'est un nouvel élément.
        ElementDraft(
          type: source.type,
          label: source.label,
          content: source.content,
          unlockCode: source.unlockCode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = SurpriseColors.fromHex(_draft.color);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayFor(colors.base),
      child: Scaffold(
        backgroundColor: AppTheme.white,
        bottomNavigationBar: BottomActions(
          color: AppTheme.white,
          children: [
            Expanded(
              flex: 4,
              child: AppButton.secondary(
                label: context.l10n.elementShort,
                icon: Icons.add_rounded,
                onTap: _openElement,
              ),
            ),
            Expanded(
              flex: 5,
              child: AppButton(
                label: widget.saveLabel,
                loading: widget.saving,
                onTap: _trySave,
              ),
            ),
          ],
        ),
        body: Stack(
          children: [
            // La couleur continue au-dessus de la page quand on tire dessus.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 200,
              child: ColoredBox(color: colors.base),
            ),
            CustomScrollView(
              controller: _scroll,
              slivers: [
                SliverToBoxAdapter(
                  child: Stack(
                    children: [
                      // Un seul aplat derrière l'en-tête et les coins du
                      // panneau, arrêté avant le bas : aucun liseré aux
                      // jonctions.
                      Positioned.fill(
                        bottom: 40,
                        child: ColoredBox(color: colors.base),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [_buildHeader(colors), _buildPanel()],
                      ),
                    ],
                  ),
                ),
                DecoratedSliver(
                  decoration: const BoxDecoration(color: AppTheme.white),
                  sliver: SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverReorderableList(
                      itemCount: _draft.elements.length,
                      onReorderItem: (from, to) => setState(() {
                        final item = _draft.elements.removeAt(from);
                        _draft.elements.insert(to, item);
                      }),
                      proxyDecorator: (child, _, __) =>
                          Material(color: Colors.transparent, child: child),
                      itemBuilder: (_, index) => _buildElement(index),
                    ),
                  ),
                ),
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: ColoredBox(color: AppTheme.white),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Zone de couleur ──────────────────────────────────────────────────────

  Widget _buildHeader(SurpriseColors colors) {
    final top = MediaQuery.paddingOf(context).top;
    return ClipRect(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        color: colors.base,
        child: Stack(
          children: [
            Positioned(
              right: -30,
              top: top + 26,
              child: GiantEmoji(_draft.emoji, size: 216),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, top + 8, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const RoundBackButton(),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 116, 0),
                    child: _buildTitleField(colors),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _pickEmoji,
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: Text(context.l10n.changeEmoji),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.white,
                      foregroundColor: AppTheme.ink,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      textStyle: AppTheme.section.copyWith(fontSize: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _ColorSwatches(
                    selected: _draft.color.toUpperCase(),
                    extra: ColorUtils.palette.contains(_initialColor)
                        ? null
                        : _initialColor,
                    ring: colors.on,
                    onSelected: (hex) => setState(() => _draft.color = hex),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleField(SurpriseColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.titleLabel,
          style: AppTheme.section.copyWith(fontSize: 15, color: colors.on),
        ),
        const SizedBox(height: 4),
        // Déjà très grand : on n'applique pas le réglage de taille du texte.
        MediaQuery.withNoTextScaling(
          child: TextField(
            controller: _draft.title,
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [FilteringTextInputFormatter.singleLineFormatter],
            cursorColor: colors.on,
            style: AppTheme.display.copyWith(
              fontSize: 34,
              height: 1.05,
              color: colors.on,
            ),
            decoration: InputDecoration(
              isCollapsed: true,
              filled: false,
              contentPadding: const EdgeInsets.only(bottom: 6),
              border: UnderlineInputBorder(
                borderSide: BorderSide(color: colors.on, width: 1.5),
              ),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: colors.on, width: 1.5),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: colors.on, width: 3),
              ),
            ),
          ),
        ),
        if (_titleMissing) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppTheme.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: ErrorNote(context.l10n.titleRequired),
          ),
        ],
      ],
    );
  }

  void _pickEmoji() {
    showAppSheet<void>(
      context,
      (_) => EmojiPickerSheet(
        selected: _draft.emoji,
        colors: SurpriseColors.fromHex(_draft.color),
        onSelected: (emoji) => setState(() => _draft.emoji = emoji),
      ),
    );
  }

  // ─── Panneau blanc ────────────────────────────────────────────────────────

  Widget _buildPanel() {
    final count = _draft.elements.length;
    return WhitePanel(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LabeledField(
            label: context.l10n.subtitleLabel,
            child: TextField(
              controller: _draft.subtitle,
              textCapitalization: TextCapitalization.sentences,
              style: AppTheme.body,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            context.l10n.elementsTotal(count),
            style: AppTheme.section.copyWith(fontSize: 19),
          ),
          const SizedBox(height: 4),
          Text(
            count == 0
                ? context.l10n.elementsHint
                : context.l10n.editElementsHint,
            style: AppTheme.hint,
          ),
        ],
      ),
    );
  }

  Widget _buildElement(int index) {
    final element = _draft.elements[index];
    return ReorderableDelayedDragStartListener(
      key: ObjectKey(element),
      index: index,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: AppTheme.grey,
          borderRadius: BorderRadius.circular(AppTheme.radiusButton),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _openElement(index: index),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
              child: Row(
                children: [
                  Icon(element.type.icon, size: 21),
                  const SizedBox(width: 14),
                  Expanded(child: _buildElementText(element, index)),
                  IconButton(
                    onPressed: () => _duplicate(index),
                    icon: const Icon(Icons.copy_rounded, size: 19),
                    tooltip: context.l10n.duplicate,
                  ),
                  IconButton(
                    onPressed: () =>
                        setState(() => _draft.elements.removeAt(index)),
                    icon: const Icon(Icons.close_rounded, size: 21),
                    tooltip: context.l10n.delete,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildElementText(ElementDraft element, int index) {
    // L'adresse d'une image ne dit rien au créateur : on montre le type.
    final summary =
        element.type.isGame ||
            element.type == ElementType.image ||
            element.content.isEmpty
        ? element.type.label(context)
        : element.content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                element.label.isEmpty
                    ? context.l10n.elementN(index + 1)
                    : element.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.section.copyWith(fontSize: 16),
              ),
            ),
            if (widget.markNewElements && element.isNew) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.ink,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  context.l10n.newBadge,
                  style: AppTheme.section.copyWith(
                    fontSize: 11,
                    color: AppTheme.white,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 1),
        Text(
          '$summary · ${element.unlockCode.toUpperCase()}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.hint,
        ),
      ],
    );
  }
}

// ─── Couleurs ─────────────────────────────────────────────────────────────────

class _ColorSwatches extends StatelessWidget {
  final String selected;
  final String? extra;
  final Color ring;
  final ValueChanged<String> onSelected;

  const _ColorSwatches({
    required this.selected,
    required this.extra,
    required this.ring,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final names = [
      l.colorBlue,
      l.colorCoral,
      l.colorTeal,
      l.colorPurple,
      l.colorPink,
      l.colorGreen,
      l.colorBlack,
    ];
    final options = [
      if (extra != null) (extra!, l.colorCurrent),
      for (final (i, hex) in ColorUtils.palette.indexed) (hex, names[i]),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 6.0;
        final size = math.min(
          46.0,
          (constraints.maxWidth - gap * (options.length - 1)) / options.length,
        );
        return Row(
          spacing: gap,
          children: [
            for (final (hex, name) in options)
              Semantics(
                button: true,
                selected: hex == selected,
                label: name,
                child: GestureDetector(
                  onTap: () => onSelected(hex),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      color: ColorUtils.fromHex(hex),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: hex == selected
                            ? ring
                            : ring.withValues(alpha: 0.6),
                        width: hex == selected ? 4 : 1.5,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
