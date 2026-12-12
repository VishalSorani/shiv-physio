import 'package:get/get.dart';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '/core/constants/app_colors.dart';
import '/data/models/treatment_plan_attachment.dart';
import '/data/modules/patients_repository.dart';
import 'app_buttons.dart';
import 'app_card.dart';
import 'app_icon.dart';
import 'app_snackbar.dart';
import 'app_tappable.dart';

/// Attachment changes made on a form: uploaded files that are kept, plus
/// newly picked local files.
class AttachmentDraft {
  final List<TreatmentPlanAttachment> kept;
  final List<PendingAttachment> pending;

  AttachmentDraft(List<TreatmentPlanAttachment> existing)
    : kept = List.of(existing),
      pending = [];
}

/// Opens an uploaded file: photos inside the app, documents in another app.
Future<void> openAttachment(
  BuildContext context,
  TreatmentPlanAttachment file,
) async {
  if (file.isImage) {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => _PhotoPage(file: file)));
    return;
  }
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(file.url),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    // Reported below
  }
  if (!opened) {
    AppSnackBar.error(
      title: 'Could not open the file'.tr,
      message: '@name could not be opened on this phone.'.trParams({
        'name': file.name,
      }),
    );
  }
}

/// Two-column grid of uploaded files.
class AppAttachmentGrid extends StatelessWidget {
  final List<TreatmentPlanAttachment> files;

  /// Shows a remove button on every file when set.
  final ValueChanged<TreatmentPlanAttachment>? onRemove;

  const AppAttachmentGrid({super.key, required this.files, this.onRemove});

  @override
  Widget build(BuildContext context) {
    return _Grid(
      children: [
        for (final file in files)
          _FileCard(
            name: file.name,
            extension: file.extension,
            details: [
              if (file.uploadedAt != null)
                DateFormat('d MMM y').format(file.uploadedAt!.toLocal()),
              if (file.sizeBytes != null) _size(file.sizeBytes!),
            ].join(' · '),
            image: file.isImage ? CachedNetworkImageProvider(file.url) : null,
            onTap: () => openAttachment(context, file),
            onRemove: onRemove == null ? null : () => onRemove!(file),
          ),
      ],
    );
  }
}

/// Files of a form: what is uploaded already and what was just picked.
class AppAttachmentDraftGrid extends StatelessWidget {
  final AttachmentDraft draft;
  final VoidCallback onChanged;

  const AppAttachmentDraftGrid({
    super.key,
    required this.draft,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return _Grid(
      children: [
        for (final file in draft.kept)
          _FileCard(
            name: file.name,
            extension: file.extension,
            details: file.sizeBytes == null ? '' : _size(file.sizeBytes!),
            image: file.isImage ? CachedNetworkImageProvider(file.url) : null,
            onTap: () => openAttachment(context, file),
            onRemove: () {
              draft.kept.remove(file);
              onChanged();
            },
          ),
        for (final file in draft.pending)
          _FileCard(
            name: file.name,
            extension: file.extension,
            details: 'New · @size'.trParams({'size': _size(file.sizeBytes)}),
            image: file.isImage ? FileImage(File(file.path)) : null,
            onRemove: () {
              draft.pending.remove(file);
              onChanged();
            },
          ),
      ],
    );
  }
}

String _size(int bytes) {
  final kb = bytes / 1024;
  return kb < 1024 ? '${kb.ceil()} KB' : '${(kb / 1024).toStringAsFixed(1)} MB';
}

/// Camera, gallery and file buttons. Files over the upload limit are refused.
class AppFilePickButtons extends StatelessWidget {
  final ValueChanged<List<PendingAttachment>> onPicked;

  const AppFilePickButtons({super.key, required this.onPicked});

  Future<void> _pick(Future<List<PendingAttachment>> Function() pick) async {
    try {
      final files = await pick();
      const limit = PatientsRepository.maxAttachmentBytes;
      final tooLarge = files.where((f) => f.sizeBytes > limit).toList();
      if (tooLarge.isNotEmpty) {
        AppSnackBar.error(
          title: 'File too large'.tr,
          message: '@names was left out. The limit is 25 MB per file.'.trParams(
            {'names': tooLarge.map((f) => f.name).join(', ')},
          ),
        );
      }
      final accepted = files.where((f) => f.sizeBytes <= limit).toList();
      if (accepted.isNotEmpty) onPicked(accepted);
    } catch (_) {
      AppSnackBar.error(
        title: 'Could not add the file'.tr,
        message: 'Allow access to the camera and files, then try again.'.tr,
      );
    }
  }

  static Future<PendingAttachment> _fromXFile(XFile file) async =>
      PendingAttachment(
        path: file.path,
        name: file.name,
        sizeBytes: await file.length(),
      );

  Future<List<PendingAttachment>> _camera() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    return photo == null ? [] : [await _fromXFile(photo)];
  }

  Future<List<PendingAttachment>> _gallery() async {
    final photos = await ImagePicker().pickMultiImage(imageQuality: 85);
    return Future.wait(photos.map(_fromXFile));
  }

  Future<List<PendingAttachment>> _files() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: [
        ...TreatmentPlanAttachment.documentExtensions,
        ...TreatmentPlanAttachment.imageExtensions,
      ],
    );
    return [
      for (final f in result?.files ?? const <PlatformFile>[])
        if (f.path != null)
          PendingAttachment(path: f.path!, name: f.name, sizeBytes: f.size),
    ];
  }

  @override
  Widget build(BuildContext context) {
    Widget button(
      String label,
      AppIcons icon,
      Future<List<PendingAttachment>> Function() pick,
    ) => Expanded(
      child: AppButton(
        label,
        icon: icon,
        height: 48,
        style: AppButtonStyle.tint,
        onPressed: () => _pick(pick),
      ),
    );
    return Row(
      children: [
        button('Camera'.tr, AppIcons.camera, _camera),
        const SizedBox(width: 8),
        button('Gallery'.tr, AppIcons.image, _gallery),
        const SizedBox(width: 8),
        button('Files'.tr, AppIcons.document, _files),
      ],
    );
  }
}

class _Grid extends StatelessWidget {
  final List<Widget> children;

  const _Grid({required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < children.length; i += 2)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: children[i]),
                  const SizedBox(width: 12),
                  Expanded(
                    child: i + 1 < children.length
                        ? children[i + 1]
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _FileCard extends StatelessWidget {
  final String name;
  final String extension;
  final String details;
  final ImageProvider? image;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  const _FileCard({
    required this.name,
    required this.extension,
    required this.details,
    this.image,
    this.onTap,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isPdf = extension.toLowerCase() == 'pdf';
    final color = isPdf ? AppColors.danger : AppColors.primary;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        AppTappable(
          onTap: onTap,
          child: AppCard(
            padding: const EdgeInsets.all(8),
            radius: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 110,
                  width: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: isPdf ? AppColors.dangerBg : AppColors.avatar,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: image != null
                      ? Image(
                          image: image!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: AppIcon(
                              AppIcons.image,
                              size: 32,
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AppIcon(AppIcons.file, size: 32, color: color),
                            const SizedBox(height: 4),
                            Text(
                              extension.toUpperCase(),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: color,
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 8),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                if (details.isNotEmpty)
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (onRemove != null)
          Positioned(
            top: 4,
            right: 4,
            child: AppIconButton(
              AppIcons.trash,
              tooltip: 'Remove @name'.trParams({'name': name}),
              iconSize: 18,
              color: AppColors.danger,
              background: Colors.white,
              elevated: true,
              onTap: onRemove!,
            ),
          ),
      ],
    );
  }
}

class _PhotoPage extends StatelessWidget {
  final TreatmentPlanAttachment file;

  const _PhotoPage({required this.file});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.mediaDark,
      appBar: AppBar(
        backgroundColor: AppColors.mediaDark,
        foregroundColor: Colors.white,
        title: Text(
          file.name,
          style: const TextStyle(fontSize: 16, color: Colors.white),
        ),
      ),
      body: InteractiveViewer(
        maxScale: 5,
        child: Center(
          child: CachedNetworkImage(
            imageUrl: file.url,
            placeholder: (_, _) =>
                const CircularProgressIndicator(color: Colors.white),
            errorWidget: (_, _, _) => Text(
              'The photo could not be loaded.'.tr,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}
