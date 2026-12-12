import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';

import '../../../data/base_class/base_controller.dart';
import '../../../data/chat/model/base_conversation_model.dart';
import '../../../data/modules/chat_repository.dart';
import '../../../data/service/storage_service.dart';
import 'chat_conversation_screen.dart';

class UserChatListController extends BaseController {
  static const String conversationListId = 'conversation_list';
  static const String unreadBadgeId = 'unread_badge';

  final ChatRepository _chatRepository;
  final StorageService _storageService;

  UserChatListController(this._chatRepository, this._storageService);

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
    trackScreenView('user_chat_list_screen');
    // Only load conversations, don't auto-navigate
    loadConversations();
    _listenToConversations();
    _loadUnreadCount();
  }

  /// Get or create conversation with doctor when user explicitly taps on chat
  /// This is called from the dashboard controller when user taps the Messages tab
  Future<void> initializeDoctorConversation() async {
    try {
      // Get or create conversation with doctor
      final conversation = await _chatRepository
          .getOrCreateDoctorConversation();

      // Convert to BaseConversationModel for navigation
      final baseConversation = await _chatRepository.getConversation(
        conversation.id,
      );

      // Navigate directly to the conversation
      navigationService.navigateToRoute(
        UserChatConversationScreen.chatConversationScreen,
        arguments: {
          'conversationId': conversation.id,
          'conversation': baseConversation,
        },
      );

      // Track analytics
      trackAnalyticsEvent(
        'doctor_conversation_opened',
        parameters: {'conversation_id': conversation.id},
      );
    } catch (e) {
      log(
        'Error initializing doctor conversation: $e',
        name: 'UserChatListController',
      );
      // If error, just show the chat list (user can manually start conversation)
    }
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
          name: 'UserChatListController',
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
      UserChatConversationScreen.chatConversationScreen,
      arguments: {
        'conversationId': conversation.id,
        'conversation': conversation,
      },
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
