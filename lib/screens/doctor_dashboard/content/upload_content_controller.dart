import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/content_item.dart';
import '/data/modules/content_repository.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_snackbar.dart';

/// Creates a post for the patients' feed, or edits one.
class UploadContentController extends BaseController {
  static const String fileId = 'upload_content_file';
  static const String formId = 'upload_content_form';
  static const String savingId = 'upload_content_saving';

  /// Categories a post can have, with the name the doctor sees.
  static List<(ContentCategory, String)> get categories => [
    (ContentCategory.exercise, 'Exercise'.tr),
    (ContentCategory.promotional, 'Clinic news'.tr),
  ];

  final ContentRepository _contentRepository;
  final ContentItem? existing;

  UploadContentController(this._contentRepository, {this.existing});

  bool get isEditing => existing != null;

  late final TextEditingController titleController = TextEditingController(
    text: existing?.title,
  );
  late final TextEditingController captionController = TextEditingController(
    text: existing?.description,
  );

  late ContentType _type = existing?.type ?? ContentType.image;
  ContentType get type => _type;

  XFile? _file;
  XFile? get file => _file;
  bool get hasFile => _file != null || isEditing;

  late ContentCategory _category =
      existing?.category == ContentCategory.promotional
      ? ContentCategory.promotional
      : ContentCategory.exercise;
  ContentCategory get category => _category;

  late bool _publish = existing?.isPublished ?? true;
  bool get publish => _publish;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  @override
  void onInit() {
    super.onInit();
    trackScreenView('doctor_new_post_screen');
  }

  @override
  void onClose() {
    titleController.dispose();
    captionController.dispose();
    super.onClose();
  }

  Future<void> onPickFile() async {
    if (_isSaving) return;
    final index = await showAppOptions(
      Get.context!,
      title: 'Add a photo or video'.tr,
      options: [
        'Photo from gallery'.tr,
        'Video from gallery'.tr,
        'Take a photo'.tr,
        'Record a video'.tr,
      ],
    );
    if (index == null) return;
    final isVideo = index.isOdd;
    final source = index < 2 ? ImageSource.gallery : ImageSource.camera;
    try {
      final picker = ImagePicker();
      final picked = isVideo
          ? await picker.pickVideo(source: source)
          : await picker.pickImage(source: source, imageQuality: 85);
      if (picked == null) return;
      _file = picked;
      _type = isVideo ? ContentType.video : ContentType.image;
      update([fileId]);
    } catch (_) {
      AppSnackBar.error(
        title: 'Could not open the camera or gallery'.tr,
        message: 'Allow access in your phone settings, then try again.'.tr,
      );
    }
  }

  void onCategoryChanged(ContentCategory category) {
    _category = category;
    update([formId]);
  }

  void onPublishChanged(bool publish) {
    _publish = publish;
    update([formId, savingId]);
  }

  Future<void> onSave() async {
    if (_isSaving) return;
    final title = titleController.text.trim();
    if (!hasFile || title.isEmpty) {
      AppSnackBar.error(
        title: 'Post not complete'.tr,
        message: hasFile
            ? 'Give the post a title.'.tr
            : 'Add a photo or video.'.tr,
      );
      return;
    }
    final caption = captionController.text.trim();
    _isSaving = true;
    update([savingId]);
    try {
      await handleAsyncOperation(() async {
        final file = _file;
        final fileUrl = file == null
            ? existing!.fileUrl
            : await _contentRepository.uploadFileToStorage(
                filePath: file.path,
                fileName: file.name,
                contentType: _type,
              );
        // A video has no still image, so it gets the app's own cover
        final thumbnailUrl = _type == ContentType.image ? fileUrl : null;

        final post = existing;
        if (post == null) {
          await _contentRepository.uploadContent(
            filePath: file!.path,
            type: _type,
            category: _category,
            title: title,
            description: caption.isEmpty ? null : caption,
            fileUrl: fileUrl,
            thumbnailUrl: thumbnailUrl,
            isPublished: _publish,
          );
        } else {
          await _contentRepository.updateContent(
            ContentItem(
              id: post.id,
              title: title,
              description: caption.isEmpty ? null : caption,
              type: _type,
              category: _category,
              fileUrl: fileUrl,
              thumbnailUrl: thumbnailUrl,
              fileSize: post.fileSize,
              isPublished: _publish,
              createdAt: post.createdAt,
              updatedAt: DateTime.now(),
            ),
          );
        }
      }, showLoading: false);
      trackAnalyticsEvent(isEditing ? 'content_updated' : 'content_uploaded');
      Get.back(result: true);
      AppSnackBar.success(
        title: _publish ? 'Post published'.tr : 'Draft saved'.tr,
        message: _publish
            ? 'Patients can see it in their feed.'.tr
            : 'Only you can see it.'.tr,
      );
    } catch (_) {
      // Already reported by handleAsyncOperation
      _isSaving = false;
      update([savingId]);
    }
  }

  @override
  void handleNetworkChange(bool isConnected) =>
      handleNetworkChangeDefault(isConnected);
}
