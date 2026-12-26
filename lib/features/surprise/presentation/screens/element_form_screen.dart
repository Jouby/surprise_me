import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/premium/paywall_screen.dart';
import '../../../../core/premium/premium_provider.dart';

import '../../domain/entities/element_draft.dart';
import '../../domain/entities/surprise_element.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/utils/text_formatters.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_layout.dart';
import '../../../../features/word_game/presentation/widgets/word_game_form_field.dart';
import '../../../../features/puzzle_game/presentation/widgets/puzzle_game_form_field.dart';
import '../../../../features/motus_game/presentation/widgets/motus_game_form_field.dart';
import '../../../../features/scratch_game/presentation/widgets/scratch_game_form_field.dart';
import '../../../../features/code_game/presentation/widgets/code_game_form_field.dart';
import '../widgets/element_type_ui.dart';
import '../widgets/image_picker_field.dart';
import '../widgets/location_autocomplete_field.dart';

/// Page de création / édition d'un élément.
/// Si [initial] est fourni, le formulaire est pré-rempli (mode édition).
class ElementFormScreen extends StatefulWidget {
  final ElementDraft? initial;
  final SurpriseColors colors;
  final void Function(ElementDraft) onConfirm;

  const ElementFormScreen({
    super.key,
    this.initial,
    required this.colors,
    required this.onConfirm,
  });

  @override
  State<ElementFormScreen> createState() => _ElementFormScreenState();
}

class _ElementFormScreenState extends State<ElementFormScreen> {
  late ElementType _type;
  late final TextEditingController _labelController;
  late final TextEditingController _contentController;
  late final TextEditingController _codeController;
  late final TextEditingController _solveCodeController;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String? _uploadedImageUrl;
  String _wordGameWord = '';
  String? _puzzleImageUrl;
  String _motusWord = '';
  String _scratchMessage = '';
  String _codeGameCode = '';
  bool _submitted = false; // true dès le premier appui sur Ajouter/Enregistrer

  static const _contentTypes = [
    ElementType.text,
    ElementType.image,
    ElementType.date,
    ElementType.location,
  ];
  static const _gameTypes = [
    ElementType.wordGame,
    ElementType.puzzle,
    ElementType.motusGame,
    ElementType.scratchGame,
    ElementType.codeGame,
  ];

  static const _chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  bool get _isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    _type = init?.type ?? ElementType.text;
    _labelController = TextEditingController(text: init?.label ?? '');
    _contentController = TextEditingController(
      text:
          (init != null &&
              init.type != ElementType.date &&
              init.type != ElementType.image)
          ? init.content
          : '',
    );
    if (init != null && init.type == ElementType.wordGame) {
      _wordGameWord = init.content;
    }
    if (init != null && init.type == ElementType.puzzle) {
      _puzzleImageUrl = init.content;
    }
    if (init != null && init.type == ElementType.motusGame) {
      _motusWord = init.content;
    }
    if (init != null && init.type == ElementType.scratchGame) {
      _scratchMessage = init.content;
    }
    if (init != null && init.type == ElementType.codeGame) {
      _codeGameCode = init.content;
    }
    _codeController = TextEditingController(text: init?.unlockCode ?? '');
    _solveCodeController = TextEditingController(text: init?.solveCode ?? '');

    if (init != null && init.type == ElementType.date) {
      _parseInitialDate(init.content);
    }
    if (init != null && init.type == ElementType.image) {
      _uploadedImageUrl = init.content;
    }
  }

  void _parseInitialDate(String content) {
    // Format: "Samedi 12 Juillet 2025 · 19h30"
    try {
      final months = {
        'Janvier': 1,
        'Février': 2,
        'Mars': 3,
        'Avril': 4,
        'Mai': 5,
        'Juin': 6,
        'Juillet': 7,
        'Août': 8,
        'Septembre': 9,
        'Octobre': 10,
        'Novembre': 11,
        'Décembre': 12,
      };
      final parts = content.split(' · ');
      final datePart = parts[0];
      final tokens = datePart.split(' ');
      // tokens: [Samedi, 12, Juillet, 2025]
      if (tokens.length >= 4) {
        final day = int.tryParse(tokens[1]);
        final month = months[tokens[2]];
        final year = int.tryParse(tokens[3]);
        if (day != null && month != null && year != null) {
          _selectedDate = DateTime(year, month, day);
        }
      }
      if (parts.length > 1) {
        // "19h30"
        final timePart = parts[1].replaceAll('h', ':');
        final timeParts = timePart.split(':');
        if (timeParts.length == 2) {
          final h = int.tryParse(timeParts[0]);
          final m = int.tryParse(timeParts[1]);
          if (h != null && m != null) {
            _selectedTime = TimeOfDay(hour: h, minute: m);
          }
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _labelController.dispose();
    _contentController.dispose();
    _codeController.dispose();
    _solveCodeController.dispose();
    super.dispose();
  }

  String _generateCode() {
    final rng = Random.secure();
    return List.generate(6, (_) => _chars[rng.nextInt(_chars.length)]).join();
  }

  String get _dateContent {
    if (_selectedDate == null) return '';
    final d = _selectedDate!;
    final weekdays = [
      'Lundi',
      'Mardi',
      'Mercredi',
      'Jeudi',
      'Vendredi',
      'Samedi',
      'Dimanche',
    ];
    final months = [
      'Janvier',
      'Février',
      'Mars',
      'Avril',
      'Mai',
      'Juin',
      'Juillet',
      'Août',
      'Septembre',
      'Octobre',
      'Novembre',
      'Décembre',
    ];
    final base =
        '${weekdays[d.weekday - 1]} ${d.day} ${months[d.month - 1]} ${d.year}';
    if (_selectedTime != null) {
      final h = _selectedTime!.hour.toString().padLeft(2, '0');
      final m = _selectedTime!.minute.toString().padLeft(2, '0');
      return '$base · ${h}h$m';
    }
    return base;
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null) return;
    if (!mounted) return;
    setState(() => _selectedDate = date);
    final time = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (mounted) setState(() => _selectedTime = time);
  }

  String? _contentError(BuildContext context) {
    if (!_submitted) return null;
    switch (_type) {
      case ElementType.date:
        return _selectedDate == null ? context.l10n.pleaseSelectDate : null;
      case ElementType.image:
        return _uploadedImageUrl == null ? context.l10n.pleaseAddImage : null;
      case ElementType.location:
        return _contentController.text.trim().isEmpty
            ? context.l10n.pleaseEnterLocation
            : null;
      case ElementType.wordGame:
        return _wordGameWord.trim().isEmpty
            ? context.l10n.pleaseEnterWord
            : null;
      case ElementType.puzzle:
        return _puzzleImageUrl == null ? context.l10n.pleaseAddImage : null;
      case ElementType.motusGame:
        return _motusWord.trim().isEmpty ? context.l10n.pleaseEnterWord : null;
      case ElementType.scratchGame:
        return _scratchMessage.trim().isEmpty
            ? context.l10n.fieldRequired
            : null;
      case ElementType.codeGame:
        return _codeGameCode.length != 4
            ? context.l10n.codeGameInvalidCode
            : null;
      case ElementType.text:
        return _contentController.text.trim().isEmpty
            ? context.l10n.fieldRequired
            : null;
    }
  }

  void _submit() {
    setState(() => _submitted = true);

    final label = _labelController.text.trim();
    final code = _codeController.text.trim();
    String content;
    if (_type == ElementType.date) {
      content = _dateContent;
    } else if (_type == ElementType.image) {
      content = _uploadedImageUrl ?? '';
    } else if (_type == ElementType.wordGame) {
      content = _wordGameWord.trim().toUpperCase();
    } else if (_type == ElementType.puzzle) {
      content = _puzzleImageUrl ?? '';
    } else if (_type == ElementType.motusGame) {
      content = _motusWord.trim().toUpperCase();
    } else if (_type == ElementType.scratchGame) {
      content = _scratchMessage.trim();
    } else if (_type == ElementType.codeGame) {
      content = _codeGameCode.trim();
    } else {
      content = _contentController.text.trim();
    }

    if (label.isEmpty || code.isEmpty) return;
    if (content.isEmpty || _contentError(context) != null) return;

    widget.onConfirm(
      ElementDraft(
        id: widget.initial?.id,
        type: _type,
        label: label,
        content: content,
        unlockCode: code.toUpperCase(),
        solveCode: _solveCodeController.text.trim().toUpperCase(),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final locked = !context.watch<PremiumProvider>().isPremium;
    return Scaffold(
      backgroundColor: AppTheme.white,
      bottomNavigationBar: BottomActions(
        color: AppTheme.white,
        children: [
          Expanded(
            child: AppButton(
              label: _isEditing ? context.l10n.save : context.l10n.add,
              icon: _isEditing ? Icons.check_rounded : Icons.add_rounded,
              onTap: _submit,
            ),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  const RoundBackButton(grey: true),
                  Expanded(
                    child: Text(
                      _isEditing
                          ? context.l10n.editElement
                          : context.l10n.newElement,
                      style: AppTheme.section,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTypes(
                      context.l10n.elementGroupContent,
                      _contentTypes,
                    ),
                    const SizedBox(height: 20),
                    _buildTypes(
                      context.l10n.elementGroupGames,
                      _gameTypes,
                      locked: locked,
                    ),
                    const SizedBox(height: 24),
                    LabeledField(
                      label: context.l10n.elementTitleLabel,
                      error: _requiredError(_labelController),
                      child: TextField(
                        controller: _labelController,
                        textCapitalization: TextCapitalization.sentences,
                        style: AppTheme.body,
                        onChanged: (_) => _refreshErrors(),
                      ),
                    ),
                    const SizedBox(height: 18),
                    KeyedSubtree(
                      key: ValueKey(_type),
                      child: _buildContentField(),
                    ),
                    const SizedBox(height: 18),
                    _CodeField(
                      controller: _codeController,
                      colors: widget.colors,
                      labelText: context.l10n.unlockCodeLabel,
                      hintText: context.l10n.unlockCodeHint,
                      helperText: context.l10n.unlockCodeHelper,
                      infoText: context.l10n.unlockCodeInfo,
                      errorText: _requiredError(_codeController),
                      onGenerate: () => setState(
                        () => _codeController.text = _generateCode(),
                      ),
                      onChanged: (_) => _refreshErrors(),
                    ),
                    if (_type.isGame) ...[
                      const SizedBox(height: 18),
                      _CodeField(
                        controller: _solveCodeController,
                        colors: widget.colors,
                        labelText: context.l10n.solveCodeLabel,
                        hintText: context.l10n.solveCodeHint,
                        infoText: context.l10n.solveCodeInfo,
                        onGenerate: () => setState(
                          () => _solveCodeController.text = _generateCode(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _refreshErrors() {
    if (_submitted) setState(() {});
  }

  String? _requiredError(TextEditingController controller) =>
      _submitted && controller.text.trim().isEmpty
      ? context.l10n.fieldRequired
      : null;

  // ── Champ de contenu selon le type ────────────────────────────────────────

  Widget _buildContentField() {
    final error = _contentError(context);
    switch (_type) {
      case ElementType.text:
        return LabeledField(
          label: context.l10n.messageContent,
          error: error,
          child: TextField(
            controller: _contentController,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            style: AppTheme.body,
            onChanged: (_) => _refreshErrors(),
          ),
        );
      case ElementType.date:
        return LabeledField(
          label: context.l10n.elementTypeDate,
          error: error,
          child: Material(
            color: AppTheme.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusField),
              side: BorderSide(
                color: error != null ? AppTheme.danger : AppTheme.border,
                width: 1.5,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _pickDate,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 15,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _selectedDate == null
                            ? context.l10n.selectDate
                            : _dateContent,
                        style: AppTheme.body.copyWith(
                          color: _selectedDate == null ? AppTheme.muted : null,
                        ),
                      ),
                    ),
                    const Icon(Icons.calendar_today_outlined, size: 20),
                  ],
                ),
              ),
            ),
          ),
        );
      case ElementType.image:
        return LabeledField(
          label: context.l10n.elementTypeImage,
          error: error,
          child: ImagePickerField(
            initialUrl: _uploadedImageUrl,
            onUploaded: (url) => setState(() => _uploadedImageUrl = url),
          ),
        );
      case ElementType.location:
        return LocationAutocompleteField(
          initialValue: _contentController.text.isNotEmpty
              ? _contentController.text
              : null,
          onSelected: (v) {
            _contentController.text = v;
            _refreshErrors();
          },
          errorText: error,
        );
      case ElementType.puzzle:
        return PuzzleGameFormField(
          initialUrl: _puzzleImageUrl,
          onUploaded: (url) => setState(() => _puzzleImageUrl = url),
          errorText: error,
        );
      case ElementType.wordGame:
        return WordGameFormField(
          initialValue: _wordGameWord,
          onChanged: (v) {
            _wordGameWord = v;
            _refreshErrors();
          },
          errorText: error,
        );
      case ElementType.motusGame:
        return MotusGameFormField(
          initialValue: _motusWord,
          onChanged: (v) {
            _motusWord = v;
            _refreshErrors();
          },
          errorText: error,
        );
      case ElementType.scratchGame:
        return ScratchGameFormField(
          initialValue: _scratchMessage,
          colors: widget.colors,
          onChanged: (v) {
            _scratchMessage = v;
            _refreshErrors();
          },
          errorText: error,
        );
      case ElementType.codeGame:
        return CodeGameFormField(
          initialValue: _codeGameCode,
          onChanged: (v) {
            _codeGameCode = v;
            _refreshErrors();
          },
          errorText: error,
        );
    }
  }

  // ── Choix du type ─────────────────────────────────────────────────────────

  Future<void> _selectType(ElementType type) async {
    if (type == _type) return;
    if (type.isGame && !context.read<PremiumProvider>().isPremium) {
      final bought = await PaywallScreen.show(context);
      if (!bought || !mounted) return;
    }
    setState(() {
      _type = type;
      _resetFields();
    });
  }

  void _resetFields() {
    _selectedDate = null;
    _selectedTime = null;
    _uploadedImageUrl = null;
    _wordGameWord = '';
    _puzzleImageUrl = null;
    _motusWord = '';
    _scratchMessage = '';
    _codeGameCode = '';
    _contentController.clear();
    _submitted = false;
  }

  Widget _buildTypes(
    String title,
    List<ElementType> types, {
    bool locked = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(title, style: AppTheme.section),
            if (locked) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.ink,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Premium',
                  style: AppTheme.section.copyWith(
                    fontSize: 12,
                    color: AppTheme.white,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            // Sur deux rangées quand les libellés ne tiennent pas sur une
            // seule (petit écran ou texte agrandi).
            final tileWidth =
                (constraints.maxWidth - 8 * (types.length - 1)) / types.length;
            final labelWidth = MediaQuery.textScalerOf(context).scale(65);
            final perRow = tileWidth >= labelWidth
                ? types.length
                : (types.length / 2).ceil();
            return Column(
              spacing: 8,
              children: [
                for (var i = 0; i < types.length; i += perRow)
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 8,
                      children: [
                        for (var j = i; j < i + perRow; j++)
                          Expanded(
                            child: j < types.length
                                ? _buildTypeTile(types[j])
                                : const SizedBox.shrink(),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildTypeTile(ElementType type) {
    final selected = type == _type;
    final foreground = selected ? widget.colors.on : AppTheme.ink;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? widget.colors.base : AppTheme.grey,
        borderRadius: BorderRadius.circular(AppTheme.radiusField),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _selectType(type),
          child: Container(
            constraints: const BoxConstraints(minHeight: 84),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                Icon(type.icon, size: 23, color: foreground),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    // Un mot par ligne : les tuiles sont étroites.
                    type.label(context).replaceAll(' ', '\n'),
                    textAlign: TextAlign.center,
                    style: AppTheme.section.copyWith(
                      fontSize: 12.5,
                      height: 1.15,
                      color: foreground,
                    ),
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

// ─── Champ code + bouton générer + bouton info ────────────────────────────────

class _CodeField extends StatelessWidget {
  final TextEditingController controller;
  final SurpriseColors colors;
  final String labelText;
  final String hintText;
  final String infoText;
  final String? helperText;
  final String? errorText;
  final VoidCallback onGenerate;
  final ValueChanged<String>? onChanged;

  const _CodeField({
    required this.controller,
    required this.colors,
    required this.labelText,
    required this.hintText,
    required this.infoText,
    required this.onGenerate,
    this.helperText,
    this.errorText,
    this.onChanged,
  });

  void _showInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(labelText.replaceAll(' *', '')),
        content: Text(infoText),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: labelText,
      helper: helperText,
      error: errorText,
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.characters,
              style: AppTheme.section.copyWith(letterSpacing: 2),
              inputFormatters: [
                RemoveAccentsFormatter(),
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                UpperCaseTextFormatter(),
              ],
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: hintText,
                suffixIcon: IconButton(
                  onPressed: () => _showInfo(context),
                  icon: const Icon(Icons.info_outline_rounded, size: 21),
                  tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
                ),
              ),
            ),
          ),
          Tooltip(
            message: context.l10n.generateCode,
            child: FilledButton(
              onPressed: onGenerate,
              style: FilledButton.styleFrom(
                backgroundColor: colors.base,
                foregroundColor: colors.on,
                fixedSize: const Size.square(52),
                minimumSize: const Size.square(52),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusField),
                ),
              ),
              child: Icon(
                Icons.auto_awesome_outlined,
                semanticLabel: context.l10n.generateCode,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
