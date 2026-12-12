import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/screens/doctor_dashboard/chat/chat_list_controller.dart';
import '/widgets/app_chat.dart';
import '/widgets/app_kit.dart';

class DoctorChatListScreen extends BaseScreenView<DoctorChatListController> {
  static const String chatListScreen = '/doctor-chat-list';

  const DoctorChatListScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return Scaffold(
      appBar: AppPageHeader(title: 'Messages'.tr),
      body: GetBuilder<DoctorChatListController>(
        id: DoctorChatListController.conversationListId,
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
                        message: 'Chats with your patients show up here.'.tr,
                      );
              }
              final conversation = c.conversations[index];
              return AppChatTile(
                conversation: conversation,
                userId: c.getCurrentUserId(),
                onTap: () => c.onConversationTap(conversation),
                onMore: () => c.onDeleteTap(conversation),
              );
            },
          ),
        ),
      ),
    );
  }
}
