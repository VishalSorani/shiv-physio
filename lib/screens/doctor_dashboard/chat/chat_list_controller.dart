import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/base_class/base_controller.dart';
import '../../../data/chat/model/base_conversation_model.dart';
import '../../../data/modules/chat_repository.dart';
import '../../../data/service/storage_service.dart';
import '../../../utils/chat_display.dart';
import '../../../widgets/app_kit.dart';
import '../../../widgets/app_snackbar.dart';
import 'chat_conversation_screen.dart';

class DoctorChatListController extends BaseController {
  static const String conversationListId = 'conversation_list';
  static const String unreadBadgeId = 'unread_badge';

  final ChatRepository _chatRepository;
  final StorageService _storageService;

  DoctorChatListController(this._chatRepository, this._storageService);

  // State
  List<BaseConversationModel> _conversations = [];
  List<BaseConversationModel> get conversations => _conversations;

  int _totalUnreadCount = 0;
  int get totalUnreadCount => _totalUnreadCount;

  bool _isFirstLoad = true;
  bool get isFirstLoad => _isFirstLoad;

  StreamSubscription<List<BaseConversationModel>>? _conversationsSubscription;

  @override
  void onInit() {
    super.onInit();
    // Track screen view
    trackScreenView('doctor_chat_list_screen');
    loadConversations();
    _listenToConversations();
    _loadUnreadCount();
  }

  Future<void> loadConversations() async {
    try {
      await handleAsyncOperation(() async {
        _conversations = await _chatRepository.getConversations();
      }, showLoading: false);
    } catch (_) {
      // Already reported by handleAsyncOperation
    }
    _isFirstLoad = false;
    if (!isClosed) update([conversationListId]);
  }

  void _listenToConversations() {
    _conversationsSubscription?.cancel();
    _conversationsSubscription = _chatRepository.listenToConversations().listen(
      (conversations) {
        _conversations = conversations;
        update([conversationListId]);
        _loadUnreadCount();
      },
      onError: (error) {
        log(
          'Error listening to conversations: $error',
          name: 'DoctorChatListController',
        );
      },
    );
  }

  Future<void> _loadUnreadCount() async {
    try {
      _totalUnreadCount = await _chatRepository.getTotalUnreadCount();
      update([unreadBadgeId]);
    } catch (e) {
      debugPrint('Error loading unread count: $e');
    }
  }

  void onConversationTap(BaseConversationModel conversation) {
    navigationService.navigateToRoute(
      DoctorChatConversationScreen.chatConversationScreen,
      arguments: {
        'conversationId': conversation.id,
        'conversation': conversation,
      },
    );
  }

  /// Delete a conversation with all its messages and files
  Future<void> onDeleteTap(BaseConversationModel conversation) async {
    final title = conversation.titleFor(getCurrentUserId());
    final confirmed = await showAppConfirm(
      Get.context!,
      title: 'Delete chat with @name?'.trParams({'name': title}),
      message:
          'All messages and photos are deleted for both of you. '
                  'This cannot be undone.'
              .tr,
      confirmLabel: 'Delete'.tr,
      destructive: true,
    );
    if (!confirmed) return;
    await handleAsyncOperation(
      () => _chatRepository.deleteConversation(conversation.id),
    );
    _conversations.removeWhere((c) => c.id == conversation.id);
    update([conversationListId]);
    // ignore: discarded_futures
    _loadUnreadCount();
    trackAnalyticsEvent('chat_conversation_deleted');
    AppSnackBar.success(
      title: 'Chat deleted'.tr,
      message: 'The chat with @name is deleted.'.trParams({'name': title}),
    );
  }

  String? getCurrentUserId() {
    return _storageService.getUser()?.id;
  }

  @override
  void onClose() {
    _conversationsSubscription?.cancel();
    super.onClose();
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected) {
      loadConversations();
    }
  }
}
