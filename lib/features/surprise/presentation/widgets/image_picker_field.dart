import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/l10n.dart';

import '../../domain/usecases/upload_image_usecase.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_layout.dart';
import 'element_tile.dart';

class ImagePickerField extends StatefulWidget {
  final ValueChanged<String?> onUploaded;
  final String? initialUrl;

  const ImagePickerField({
    super.key,
    required this.onUploaded,
    this.initialUrl,
  });

  @override
  State<ImagePickerField> createState() => _ImagePickerFieldState();
}

class _ImagePickerFieldState extends State<ImagePickerField> {
  File? _file;
  bool _uploading = false;
  String? _error;
  String? _existingUrl; // URL déjà uploadée (mode édition)

  @override
  void initState() {
    super.initState();
    _existingUrl = widget.initialUrl;
  }

  Future<void> _pick(ImageSource source) async {
    // Résolution du use case avant tout await
    final uploadImage = context.read<UploadImageUseCase>();

    final picker = ImagePicker();
    final xfile = await picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1920,
    );
    if (xfile == null) return;
    if (!mounted) return;

    final uploadErrorMsg = context.l10n.uploadError;
    final file = File(xfile.path);
    setState(() {
      _file = file;
      _uploading = true;
      _error = null;
    });
    widget.onUploaded(null);
    try {
      final url = await uploadImage(file);
      if (!mounted) return;
      widget.onUploaded(url);
      setState(() => _uploading = false);
    } catch (e) {
      debugPrint('❌ uploadImage error: $e');
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _error = uploadErrorMsg;
        _file = null;
      });
      widget.onUploaded(null);
    }
  }

  void _showSourcePicker() {
    showAppSheet<void>(
      context,
      (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              Text(context.l10n.addImage, style: AppTheme.title),
              const SizedBox(height: 4),
              AppButton.secondary(
                label: context.l10n.gallery,
                icon: Icons.photo_library_outlined,
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pick(ImageSource.gallery);
                },
              ),
              AppButton.secondary(
                label: context.l10n.camera,
                icon: Icons.photo_camera_outlined,
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pick(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _clear() {
    setState(() {
      _file = null;
      _existingUrl = null;
    });
    widget.onUploaded(null);
  }

  @override
  Widget build(BuildContext context) {
    final picture = _file != null
        ? Image.file(_file!, fit: BoxFit.cover)
        : _existingUrl != null
        ? Image.network(
            _existingUrl!,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const MissingPicture(),
          )
        : null;
    return picture == null ? _buildEmpty() : _buildPreview(picture);
  }

  Widget _buildEmpty() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: AppTheme.grey,
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _showSourcePicker,
            child: SizedBox(
              width: double.infinity,
              height: 140,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 10,
                children: [
                  const Icon(Icons.add_photo_alternate_outlined, size: 32),
                  Text(
                    context.l10n.galleryOrCamera,
                    style: AppTheme.section.copyWith(fontSize: 15),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_error != null) ...[const SizedBox(height: 8), ErrorNote(_error!)],
      ],
    );
  }

  Widget _buildPreview(Widget picture) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      child: SizedBox(
        width: double.infinity,
        height: 200,
        child: Stack(
          fit: StackFit.expand,
          children: [
            picture,
            if (_uploading)
              ColoredBox(
                color: Colors.black.withValues(alpha: 0.6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 12,
                  children: [
                    const CircularProgressIndicator(
                      color: AppTheme.white,
                      strokeWidth: 2.5,
                    ),
                    Text(
                      context.l10n.uploading,
                      style: AppTheme.section.copyWith(color: AppTheme.white),
                    ),
                  ],
                ),
              )
            else ...[
              Positioned(
                top: 10,
                right: 10,
                child: RoundIconButton(
                  icon: Icons.close_rounded,
                  tooltip: context.l10n.delete,
                  onTap: _clear,
                ),
              ),
              Positioned(
                bottom: 10,
                right: 10,
                child: FilledButton.icon(
                  onPressed: _showSourcePicker,
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: Text(context.l10n.change),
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
              ),
            ],
          ],
        ),
      ),
    );
  }
}
