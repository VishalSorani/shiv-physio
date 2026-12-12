import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/screens/user_dashboard/chat/chat_conversation_controller.dart';
import '/utils/chat_display.dart';
import '/widgets/app_chat.dart';
import '/widgets/app_kit.dart';

class UserChatConversationScreen
    extends BaseScreenView<UserChatConversationController> {
  static const String chatConversationScreen = '/user-chat-conversation';

  const UserChatConversationScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return Scaffold(
      body: GetBuilder<UserChatConversationController>(
        id: UserChatConversationController.messageListId,
        builder: (c) {
          final conversation = c.conversation;
          final isGroup = conversation?.isGroupChat ?? false;
          return Column(
            children: [
              AppPageHeader(
                title:
                    conversation?.titleFor(c.getCurrentUserId()) ?? 'Chat'.tr,
              ),
              Expanded(
                child: c.messages.isEmpty
                    ? c.isFirstLoad
                          ? const AppLoading()
                          : Center(
                              child: SingleChildScrollView(
                                child: AppEmptyState(
                                  icon: AppIcons.chat,
                                  title: 'No messages yet'.tr,
                                  message: 'Write the first message below.'.tr,
                                ),
                              ),
                            )
                    : ListView.separated(
                        reverse: true,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        itemCount: c.messages.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          final message = c.messages[index];
                          final isMine = c.isMyMessage(message);
                          return AppChatBubble(
                            message: message,
                            isMine: isMine,
                            senderName: isGroup && !isMine
                                ? c.getSenderName(message)
                                : null,
                          );
                        },
                      ),
              ),
              GetBuilder<UserChatConversationController>(
                id: UserChatConversationController.sendButtonId,
                builder: (c) => AppChatInput(
                  controller: c.messageController,
                  onChanged: c.onTextChanged,
                  onSend: c.sendMessage,
                  onPickPhoto: c.onPickPhoto,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
