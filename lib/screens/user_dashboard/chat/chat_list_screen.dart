import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/screens/user_dashboard/chat/chat_list_controller.dart';
import '/widgets/app_chat.dart';
import '/widgets/app_kit.dart';

class UserChatListScreen extends BaseScreenView<UserChatListController> {
  static const String chatListScreen = '/user-chat-list';

  const UserChatListScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return Scaffold(
      appBar: AppPageHeader(title: 'Messages'.tr),
      body: GetBuilder<UserChatListController>(
        id: UserChatListController.conversationListId,
        builder: (c) => RefreshIndicator(
          onRefresh: c.loadConversations,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            itemCount: c.conversations.isEmpty ? 1 : c.conversations.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, index) {
              if (c.conversations.isEmpty) {
                return c.isFirstLoad
                    ? const AppLoading()
                    : AppEmptyState(
                        icon: AppIcons.chat,
                        title: 'No messages yet'.tr,
                        message: 'Your chats with the clinic show up here.'.tr,
                      );
              }
              final conversation = c.conversations[index];
              return AppChatTile(
                conversation: conversation,
                userId: c.getCurrentUserId(),
                onTap: () => c.onConversationTap(conversation),
              );
            },
          ),
        ),
      ),
    );
  }
}
