import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Page à fond plein, avec des icônes de barre d'état lisibles sur ce fond.
class ColorPage extends StatelessWidget {
  final Color color;
  final Widget body;
  final Widget? bottomBar;

  const ColorPage({
    super.key,
    required this.color,
    required this.body,
    this.bottomBar,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayFor(color),
      child: Scaffold(
        backgroundColor: color,
        body: body,
        bottomNavigationBar: bottomBar,
      ),
    );
  }
}

/// Barre d'actions fixée en bas de l'écran.
class BottomActions extends StatelessWidget {
  final Color color;
  final List<Widget> children;

  const BottomActions({super.key, required this.color, required this.children});

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context).bottom;
    return ColoredBox(
      color: color,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, safe > 0 ? safe + 6 : 16),
        child: Row(spacing: 10, children: children),
      ),
    );
  }
}

/// Panneau blanc à grands coins arrondis, posé sous une zone de couleur.
class WhitePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const WhitePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 28, 20, 20),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: const BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusPanel),
        ),
      ),
      child: child,
    );
  }
}

/// Titre d'écran sur une ligne, réduit s'il ne tient pas.
class PageTitle extends StatelessWidget {
  final String text;

  const PageTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Semantics(
          header: true,
          child: Text(text, style: AppTheme.display),
        ),
      ),
    );
  }
}

/// Barre de progression en segments : un par élément.
class SegmentedProgress extends StatelessWidget {
  final int value;
  final int total;
  final Color on;
  final Color off;

  const SegmentedProgress({
    super.key,
    required this.value,
    required this.total,
    required this.on,
    required this.off,
  });

  @override
  Widget build(BuildContext context) {
    if (total <= 0) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: Row(
        // Au-delà d'une douzaine d'éléments, les espaces mangeraient la barre.
        spacing: total > 12 ? 2 : 5,
        children: [
          for (var i = 0; i < total; i++)
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 8,
                decoration: BoxDecoration(
                  color: i < value ? on : off,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Champ de formulaire avec son libellé au-dessus.
class LabeledField extends StatelessWidget {
  final String label;
  final String? helper;
  final String? error;
  final Widget child;

  const LabeledField({
    super.key,
    required this.label,
    required this.child,
    this.helper,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTheme.section.copyWith(fontSize: 15)),
        const SizedBox(height: 8),
        child,
        if (error != null) ...[
          const SizedBox(height: 8),
          ErrorNote(error!),
        ] else if (helper != null) ...[
          const SizedBox(height: 8),
          Text(helper!, style: AppTheme.hint),
        ],
      ],
    );
  }
}

/// Message d'erreur : icône et texte, annoncé par les lecteurs d'écran.
class ErrorNote extends StatelessWidget {
  final String message;
  final Color color;

  const ErrorNote(this.message, {super.key, this.color = AppTheme.danger});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppTheme.hint.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Feuille du bas (choix d'emoji, partage, source d'image).
Future<T?> showAppSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.white,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTheme.radiusPanel),
      ),
    ),
    clipBehavior: Clip.antiAlias,
    builder: builder,
  );
}

void showAppMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Champ de saisie d'un code, en grandes lettres espacées.
class CodeInput extends StatelessWidget {
  final TextEditingController controller;
  final List<TextInputFormatter> formatters;
  final VoidCallback onSubmitted;
  final ValueChanged<String>? onChanged;
  final Color accent;
  final String label;

  const CodeInput({
    super.key,
    required this.controller,
    required this.formatters,
    required this.onSubmitted,
    required this.label,
    this.onChanged,
    this.accent = AppTheme.ink,
  });

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTheme.radiusButton),
      borderSide: BorderSide(color: accent, width: width),
    );
    return Semantics(
      label: label,
      child: TextField(
        controller: controller,
        autofocus: true,
        autocorrect: false,
        enableSuggestions: false,
        textCapitalization: TextCapitalization.characters,
        inputFormatters: formatters,
        textAlign: TextAlign.center,
        style: AppTheme.code,
        cursorColor: accent,
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 15,
          ),
          enabledBorder: border(2),
          focusedBorder: border(2.5),
        ),
        onChanged: onChanged,
        onSubmitted: (_) => onSubmitted(),
      ),
    );
  }
}
