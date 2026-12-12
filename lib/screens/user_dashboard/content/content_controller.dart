import 'package:get/get.dart';
import 'package:flutter/material.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/content_item.dart';
import '/data/modules/content_repository.dart';
import '/data/service/storage_service.dart';

/// Clinic feed: swipeable posts with category filters and saved posts.
class ContentController extends BaseController {
  static const String feedId = 'content_feed';

  static List<String> get filters => [
    'All'.tr,
    'Exercises'.tr,
    'Updates'.tr,
    'Saved'.tr,
  ];
  static const int savedFilter = 3;

  final ContentRepository _contentRepository;
  final StorageService _storageService;

  ContentController(this._contentRepository, this._storageService);

  List<ContentItem> _contentItems = [];
  List<ContentItem> get contentItems => _contentItems;

  Set<String> _savedIds = {};
  int get savedCount => _contentItems.where(isSaved).length;

  int _filter = 0;
  int get filter => _filter;

  int _page = 0;
  int get page => _page;

  PageController _pageController = PageController();
  PageController get pageController => _pageController;

  bool _muted = true;
  bool get muted => _muted;

  bool _loading = true;
  bool get loading => _loading;

  bool _failed = false;
  bool get failed => _failed;

  /// Posts for the selected filter.
  List<ContentItem> get visibleItems => switch (_filter) {
    1 =>
      _contentItems
          .where((i) => i.category == ContentCategory.exercise)
          .toList(),
    2 =>
      _contentItems
          .where((i) => i.category == ContentCategory.promotional)
          .toList(),
    savedFilter => _contentItems.where(isSaved).toList(),
    _ => _contentItems,
  };

  bool isSaved(ContentItem item) => _savedIds.contains(item.id);

  @override
  void onInit() {
    super.onInit();
    _savedIds = _storageService.getSavedPosts();
    loadContent();
  }

  @override
  void onClose() {
    _pageController.dispose();
    super.onClose();
  }

  Future<void> loadContent() async {
    _failed = false;
    try {
      _contentItems = await handleAsyncOperation(
        _contentRepository.getContentItemsForPatients,
        showLoading: false,
      );
    } catch (_) {
      _failed = true; // Already reported by handleAsyncOperation
    } finally {
      _loading = false;
      update([feedId]);
    }
  }

  void onFilterChanged(int index) => _show(filter: index);

  /// Show one post, e.g. when it was tapped on the home screen.
  void openPost(ContentItem item) {
    final index = _contentItems.indexWhere((i) => i.id == item.id);
    _show(filter: 0, page: index < 0 ? 0 : index);
  }

  void _show({required int filter, int page = 0}) {
    final old = _pageController;
    _filter = filter;
    _page = page;
    _pageController = PageController(initialPage: page);
    update([feedId]);
    // The old PageView is still attached until the next frame
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void onPageChanged(int index) {
    _page = index;
    update([feedId]);
  }

  void onToggleMute() {
    _muted = !_muted;
    update([feedId]);
  }

  Future<void> onToggleSave(ContentItem item) async {
    if (!_savedIds.remove(item.id)) _savedIds.add(item.id);
    update([feedId]);
    await _storageService.setSavedPosts(_savedIds);
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected && _failed) loadContent();
  }
}
