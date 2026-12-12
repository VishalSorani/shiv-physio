import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/content_item.dart';
import '/data/modules/content_repository.dart';
import '/screens/doctor_dashboard/content/upload_content_binding.dart';
import '/screens/doctor_dashboard/content/upload_content_screen.dart';
import '/widgets/app_content_viewer.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_snackbar.dart';

/// Posts the doctor has made: published ones and drafts.
class ContentManagementController extends BaseController {
  static const String contentId = 'content_management_content';

  final ContentRepository _contentRepository;

  ContentManagementController(this._contentRepository);

  bool _isLoading = true;
  @override
  bool get isLoading => _isLoading;
  bool _failed = false;
  bool get failed => _failed;

  bool _showDrafts = false;
  bool get showDrafts => _showDrafts;

  List<ContentItem> _items = [];
  List<ContentItem> get _published =>
      _items.where((i) => i.isPublished).toList();
  List<ContentItem> get _drafts => _items.where((i) => !i.isPublished).toList();
  List<ContentItem> get visibleItems => _showDrafts ? _drafts : _published;

  List<String> get tabLabels => [
    'Published · @count'.trParams({'count': '${_published.length}'}),
    'Drafts · @count'.trParams({'count': '${_drafts.length}'}),
  ];

  @override
  void onInit() {
    super.onInit();
    trackScreenView('doctor_content_screen');
    refreshContentItems();
  }

  Future<void> refreshContentItems() async {
    try {
      _items = await _contentRepository.getContentItems();
      _failed = false;
    } catch (_) {
      _failed = true; // Logged by the repository
    }
    _isLoading = false;
    update([contentId]);
  }

  Future<void> retry() {
    _isLoading = true;
    update([contentId]);
    return refreshContentItems();
  }

  void onTabChanged(int index) {
    _showDrafts = index == 1;
    update([contentId]);
  }

  Future<void> onPostTap(ContentItem item) async {
    final actions = [
      'View'.tr,
      'Edit'.tr,
      item.isPublished ? 'Move to drafts'.tr : 'Publish'.tr,
      'Delete'.tr,
    ];
    final index = await showAppOptions(
      Get.context!,
      title: item.title,
      options: actions,
    );
    switch (index) {
      case 0:
        showContentViewer(item);
      case 1:
        await _edit(item);
      case 2:
        await _setPublished(item, !item.isPublished);
      case 3:
        await _delete(item);
    }
  }

  Future<void> _edit(ContentItem item) async {
    final saved = await Get.to<bool>(
      () => const UploadContentScreen(),
      binding: UploadContentBinding(existing: item),
    );
    if (saved == true) await refreshContentItems();
  }

  Future<void> _setPublished(ContentItem item, bool publish) async {
    await handleAsyncOperation(
      () =>
          _contentRepository.updateContent(item.copyWith(isPublished: publish)),
    );
    await refreshContentItems();
    AppSnackBar.success(
      title: publish ? 'Post published'.tr : 'Moved to drafts'.tr,
      message: publish
          ? 'Patients can see it in their feed.'.tr
          : 'Only you can see it now.'.tr,
    );
  }

  Future<void> _delete(ContentItem item) async {
    final confirmed = await showAppConfirm(
      Get.context!,
      title: 'Delete this post?'.tr,
      message: '"@title" is removed for all patients. This cannot be undone.'
          .trParams({'title': item.title}),
      confirmLabel: 'Delete'.tr,
      destructive: true,
    );
    if (!confirmed) return;
    await handleAsyncOperation(() => _contentRepository.deleteContent(item.id));
    await refreshContentItems();
    AppSnackBar.success(title: 'Post deleted'.tr, message: item.title);
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected) refreshContentItems();
  }
}
