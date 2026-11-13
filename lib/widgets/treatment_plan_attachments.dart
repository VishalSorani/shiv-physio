import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../data/models/treatment_plan_attachment.dart';
import 'app_snackbar.dart';

/// Holds the attachment changes made in the treatment plan dialog:
/// already-uploaded files the doctor keeps, plus newly picked local files.
class AttachmentDraft {
  final List<TreatmentPlanAttachment> kept;
  final List<PendingAttachment> pending;

  AttachmentDraft(List<TreatmentPlanAttachment> existing)
    : kept = List.of(existing),
      pending = [];

  int get count => kept.length + pending.length;
}

const int _maxAttachmentBytes = 25 * 1024 * 1024;

/// Editable attachments section for the create/edit treatment plan dialog.
class TreatmentPlanAttachmentsEditor extends StatefulWidget {
  final AttachmentDraft draft;
  final bool isDark;

  const TreatmentPlanAttachmentsEditor({
    super.key,
    required this.draft,
    required this.isDark,
  });

  @override
  State<TreatmentPlanAttachmentsEditor> createState() =>
      _TreatmentPlanAttachmentsEditorState();
}

class _TreatmentPlanAttachmentsEditorState
    extends State<TreatmentPlanAttachmentsEditor> {
  bool _picking = false;

  Future<void> _pickPhotos() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final images = await ImagePicker().pickMultiImage(imageQuality: 85);
      final added = <PendingAttachment>[];
      for (final image in images) {
        final size = await image.length();
        added.add(
          PendingAttachment(
            path: image.path,
            name: image.name,
            sizeBytes: size,
          ),
        );
      }
      _addPending(added);
    } catch (e) {
      AppSnackBar.error(title: 'Error', message: 'Could not open gallery');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _pickDocuments() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: [
          ...TreatmentPlanAttachment.documentExtensions,
          ...TreatmentPlanAttachment.imageExtensions,
        ],
      );
      if (result == null) return;
      final added = result.files
          .where((f) => f.path != null)
          .map(
            (f) => PendingAttachment(
              path: f.path!,
              name: f.name,
              sizeBytes: f.size,
            ),
          )
          .toList();
      _addPending(added);
    } catch (e) {
      AppSnackBar.error(title: 'Error', message: 'Could not open files');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _addPending(List<PendingAttachment> files) {
    final tooLarge = files.where((f) => f.sizeBytes > _maxAttachmentBytes);
    if (tooLarge.isNotEmpty) {
      AppSnackBar.error(
        title: 'File too large',
        message:
            '${tooLarge.map((f) => f.name).join(', ')} skipped (max 25 MB each)',
      );
    }
    final ok = files.where((f) => f.sizeBytes <= _maxAttachmentBytes);
    if (ok.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() => widget.draft.pending.addAll(ok));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final draft = widget.draft;
    final labelColor = isDark ? Colors.grey.shade300 : Colors.grey.shade700;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          draft.count == 0 ? 'Attachments' : 'Attachments (${draft.count})',
          style: TextStyle(
            fontSize: AppConstants.body2Size,
            fontWeight: FontWeight.w600,
            color: labelColor,
          ),
        ),
        const SizedBox(height: AppConstants.spacing1),
        Text(
          'Photos, PDF, PPT or Word files for patient records',
          style: TextStyle(
            fontSize: AppConstants.captionSize,
            color: isDark ? Colors.grey.shade500 : Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: AppConstants.spacing2),
        Row(
          children: [
            Expanded(
              child: _PickButton(
                icon: Icons.photo_library_outlined,
                label: 'Photos',
                onTap: _picking ? null : _pickPhotos,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: AppConstants.spacing2),
            Expanded(
              child: _PickButton(
                icon: Icons.attach_file,
                label: 'Documents',
                onTap: _picking ? null : _pickDocuments,
                isDark: isDark,
              ),
            ),
          ],
        ),
        if (draft.count > 0) ...[
          const SizedBox(height: AppConstants.spacing3),
          Wrap(
            spacing: AppConstants.spacing2,
            runSpacing: AppConstants.spacing2,
            children: [
              ...draft.kept.map(
                (a) => _AttachmentTile(
                  name: a.name,
                  extension: a.extension,
                  image: a.isImage ? CachedNetworkImageProvider(a.url) : null,
                  isDark: isDark,
                  onRemove: () => setState(() => draft.kept.remove(a)),
                ),
              ),
              ...draft.pending.map(
                (p) => _AttachmentTile(
                  name: p.name,
                  extension: p.extension,
                  image: p.isImage ? FileImage(File(p.path)) : null,
                  isDark: isDark,
                  isNew: true,
                  onRemove: () => setState(() => draft.pending.remove(p)),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Read-only attachments grid shown on an expanded treatment plan card.
class TreatmentPlanAttachmentsView extends StatelessWidget {
  final List<TreatmentPlanAttachment> attachments;
  final bool isDark;

  const TreatmentPlanAttachmentsView({
    super.key,
    required this.attachments,
    required this.isDark,
  });

  Future<void> _open(BuildContext context, TreatmentPlanAttachment a) async {
    HapticFeedback.lightImpact();
    if (a.isImage) {
      showDialog(
        context: context,
        builder: (_) => _ImageViewerDialog(url: a.url, name: a.name),
      );
      return;
    }
    final opened = await launchUrl(
      Uri.parse(a.url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      AppSnackBar.error(title: 'Error', message: 'Could not open ${a.name}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppConstants.spacing2,
      runSpacing: AppConstants.spacing2,
      children: attachments
          .map(
            (a) => _AttachmentTile(
              name: a.name,
              extension: a.extension,
              image: a.isImage ? CachedNetworkImageProvider(a.url) : null,
              isDark: isDark,
              onTap: () => _open(context, a),
            ),
          )
          .toList(),
    );
  }
}

class _PickButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool isDark;

  const _PickButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary.withValues(alpha: isDark ? 0.15 : 0.08),
      borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: AppConstants.spacing2),
              Text(
                label,
                style: const TextStyle(
                  fontSize: AppConstants.body2Size,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  final String name;
  final String extension;
  final ImageProvider? image;
  final bool isDark;
  final bool isNew;
  final VoidCallback? onRemove;
  final VoidCallback? onTap;

  const _AttachmentTile({
    required this.name,
    required this.extension,
    required this.image,
    required this.isDark,
    this.isNew = false,
    this.onRemove,
    this.onTap,
  });

  ({IconData icon, Color color}) get _docStyle {
    switch (extension) {
      case 'pdf':
        return (icon: Icons.picture_as_pdf, color: const Color(0xFFD32F2F));
      case 'ppt':
      case 'pptx':
        return (icon: Icons.slideshow, color: const Color(0xFFE65100));
      case 'doc':
      case 'docx':
        return (icon: Icons.description, color: const Color(0xFF1565C0));
      default:
        return (icon: Icons.insert_drive_file, color: Colors.grey.shade600);
    }
  }

  @override
  Widget build(BuildContext context) {
    const size = 76.0;
    final borderColor = isDark ? Colors.grey.shade700 : Colors.grey.shade300;
    final doc = _docStyle;

    Widget preview;
    if (image != null) {
      preview = Image(
        image: image!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            Icon(Icons.broken_image_outlined, color: Colors.grey.shade500),
      );
    } else {
      preview = Container(
        width: size,
        height: size,
        color: doc.color.withValues(alpha: 0.08),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(doc.icon, color: doc.color, size: 28),
            const SizedBox(height: 4),
            Text(
              extension.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: doc.color,
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      width: size,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Semantics(
                button: onTap != null,
                label: name,
                child: GestureDetector(
                  onTap: onTap,
                  child: Container(
                    width: size,
                    height: size,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusMedium,
                      ),
                      border: Border.all(
                        color: isNew ? AppColors.primary : borderColor,
                        width: isNew ? 1.5 : 1,
                      ),
                    ),
                    child: preview,
                  ),
                ),
              ),
              if (onRemove != null)
                Positioned(
                  top: -8,
                  right: -8,
                  child: Semantics(
                    button: true,
                    label: 'Remove $name',
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        onRemove!();
                      },
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDark
                                ? AppColors.surfaceDark
                                : Colors.white,
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.close,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: isDark ? Colors.grey.shade400 : Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ImageViewerDialog extends StatelessWidget {
  final String url;
  final String name;

  const _ImageViewerDialog({required this.url, required this.name});

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child: Center(
                child: CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.contain,
                  placeholder: (_, _) => const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                  errorWidget: (_, _, _) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white54,
                    size: 48,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spacing2),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Open',
                    icon: const Icon(Icons.open_in_new, color: Colors.white),
                    onPressed: () => launchUrl(
                      Uri.parse(url),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
