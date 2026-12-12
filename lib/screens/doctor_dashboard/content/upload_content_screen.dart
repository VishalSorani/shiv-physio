import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/content_item.dart';
import '/screens/doctor_dashboard/content/upload_content_controller.dart';
import '/widgets/app_exercise_thumb.dart';
import '/widgets/app_kit.dart';

/// New post, or edit an existing one.
class UploadContentScreen extends BaseScreenView<UploadContentController> {
  const UploadContentScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    const gap = SizedBox(height: 16);
    return GetBuilder<UploadContentController>(
      id: UploadContentController.savingId,
      builder: (saving) => PopScope(
        canPop: !saving.isSaving, // Leaving would lose a running upload
        child: Scaffold(
          appBar: AppPageHeader(
            title: controller.isEditing ? 'Edit post'.tr : 'New post'.tr,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              const _Media(),
              gap,
              AppTextField(
                label: 'Title'.tr,
                controller: controller.titleController,
                hint: 'Lower back stretch'.tr,
                textCapitalization: TextCapitalization.sentences,
              ),
              gap,
              AppTextField(
                label: 'Caption (optional)'.tr,
                controller: controller.captionController,
                hint: 'What to do, how often and for how long'.tr,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
              ),
              gap,
              GetBuilder<UploadContentController>(
                id: UploadContentController.formId,
                builder: (c) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppField(
                      label: 'Type of post'.tr,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final (category, label)
                              in UploadContentController.categories)
                            AppChoiceChip(
                              label: label,
                              selected: c.category == category,
                              onTap: () => c.onCategoryChanged(category),
                            ),
                        ],
                      ),
                    ),
                    gap,
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          AppRadioRow(
                            boxed: false,
                            title: 'Publish now'.tr,
                            subtitle: "Shown in every patient's feed".tr,
                            selected: c.publish,
                            onTap: () => c.onPublishChanged(true),
                          ),
                          AppRadioRow(
                            boxed: false,
                            title: 'Save as draft'.tr,
                            subtitle: 'Only you can see it'.tr,
                            selected: !c.publish,
                            onTap: () => c.onPublishChanged(false),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: AppBottomBar(
            child: AppButton(
              saving.publish ? 'Publish post'.tr : 'Save draft'.tr,
              isLoading: saving.isSaving,
              onPressed: saving.onSave,
            ),
          ),
        ),
      ),
    );
  }
}

class _Media extends StatelessWidget {
  const _Media();

  @override
  Widget build(BuildContext context) {
    return GetBuilder<UploadContentController>(
      id: UploadContentController.fileId,
      builder: (c) {
        final isVideo = c.type == ContentType.video;
        final file = c.file;
        return Row(
          children: [
            AppTappable(
              onTap: c.onPickFile,
              semanticLabel: c.hasFile
                  ? 'Change file'.tr
                  : 'Add a photo or video'.tr,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 120,
                  height: 200,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const ColoredBox(color: AppColors.media),
                      if (file != null && isVideo)
                        AppVideoCover(
                          source: file.path,
                          placeholder: const SizedBox.expand(),
                        )
                      else if (file != null)
                        Image.file(File(file.path), fit: BoxFit.cover)
                      else if (c.existing != null)
                        AppContentCover(item: c.existing),
                      if (!c.hasFile)
                        const Center(child: _Circle(AppIcons.plus))
                      else if (isVideo)
                        const Center(child: _Circle(AppIcons.play)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppButton(
                    c.hasFile ? 'Replace'.tr : 'Add photo or video'.tr,
                    height: 48,
                    style: AppButtonStyle.outline,
                    onPressed: c.onPickFile,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    file?.name ??
                        'Short videos work best. Long ones take more time '
                                'to upload.'
                            .tr,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Circle extends StatelessWidget {
  final AppIcons icon;

  const _Circle(this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        shape: BoxShape.circle,
      ),
      child: AppIcon(icon, color: AppColors.primary),
    );
  }
}
