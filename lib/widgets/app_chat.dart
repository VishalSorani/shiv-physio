import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '/core/constants/app_constants.dart';
import '/data/chat/enum/chat_enums.dart';
import '/data/chat/model/base_conversation_model.dart';
import '/data/chat/model/chat_message.dart';
import '/utils/chat_display.dart';
import '/utils/formatters.dart';
import '/widgets/app_kit.dart';

/// One conversation in the list of chats.
class AppChatTile extends StatelessWidget {
  final BaseConversationModel conversation;
  final String? userId;
  final VoidCallback onTap;
  final VoidCallback? onMore;

  const AppChatTile({
    super.key,
    required this.conversation,
    required this.userId,
    required this.onTap,
    this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    final title = conversation.titleFor(userId);
    final unread = conversation.unreadFor(userId);
    final last = conversation.lastMessage;
    return AppCard(
      padding: EdgeInsets.fromLTRB(14, 12, onMore == null ? 14 : 4, 12),
      onTap: onTap,
      child: Row(
        children: [
          AppAvatar(
            name: title,
            imageUrl: conversation.avatarFor(userId),
            size: 48,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  last?.getMessagePreview() ?? 'No messages yet'.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.w500,
                    color: unread > 0 ? AppColors.ink : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (last != null)
                Text(
                  formatChatTime(last.timestamp),
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              if (unread > 0) ...[
                const SizedBox(height: 4),
                Semantics(
                  label: '@unread unread'.trParams({'unread': '$unread'}),
                  excludeSemantics: true,
                  child: Container(
                    height: 22,
                    constraints: const BoxConstraints(minWidth: 22),
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Text(
                      unread > 99 ? '99+' : '$unread',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (onMore != null)
            AppIconButton(
              AppIcons.trash,
              tooltip: 'Delete chat with @name'.trParams({'name': title}),
              iconSize: 18,
              color: AppColors.muted,
              onTap: onMore!,
            ),
        ],
      ),
    );
  }
}

/// Message bubble: own messages teal on the right, others white on the left.
class AppChatBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMine;

  /// Sender shown above the text, in group chats.
  final String? senderName;

  const AppChatBubble({
    super.key,
    required this.message,
    required this.isMine,
    this.senderName,
  });

  @override
  Widget build(BuildContext context) {
    final isImage = message.type == MessageType.image;
    const corner = Radius.circular(18);
    const tail = Radius.circular(6);
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.76,
        ),
        padding: isImage
            ? const EdgeInsets.all(6)
            : const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          color: isMine ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: corner,
            topRight: corner,
            bottomLeft: isMine ? corner : tail,
            bottomRight: isMine ? tail : corner,
          ),
          border: isMine ? null : Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (senderName != null)
                  Text(
                    senderName!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                if (isImage)
                  _image()
                else
                  Text(
                    message.getDisplayContent(),
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      color: isMine ? Colors.white : AppColors.ink,
                    ),
                  ),
              ],
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(0, 3, isImage ? 6 : 0, 0),
              child: Text(
                formatTime(message.timestamp.toLocal()),
                style: TextStyle(
                  fontSize: 11,
                  color: isMine ? AppColors.tint : AppColors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _image() => ClipRRect(
    borderRadius: BorderRadius.circular(13),
    child: CachedNetworkImage(
      imageUrl: message.content, // Holds the link for photos
      width: 220,
      height: 220,
      fit: BoxFit.cover,
      placeholder: (_, _) =>
          const ColoredBox(color: AppColors.tint, child: AppLoading()),
      errorWidget: (_, _, _) => const ColoredBox(
        color: AppColors.tint,
        child: Center(
          child: AppIcon(AppIcons.image, size: 32, color: AppColors.primary),
        ),
      ),
    ),
  );
}

/// Photo button, text box and send button under a conversation.
class AppChatInput extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onPickPhoto;

  const AppChatInput({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onSend,
    required this.onPickPhoto,
  });

  @override
  Widget build(BuildContext context) {
    final canSend = controller.text.trim().isNotEmpty;
    return Container(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 12, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppIconButton(
                AppIcons.image,
                tooltip: 'Send a photo'.tr,
                color: AppColors.primary,
                onTap: onPickPhoto,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: TextField(
                  controller: controller,
                  onChanged: onChanged,
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Write a message'.tr,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AnimatedOpacity(
                duration: AppConstants.microAnimation,
                opacity: canSend ? 1 : 0.4,
                child: AppIconButton(
                  AppIcons.send,
                  tooltip: 'Send'.tr,
                  background: AppColors.primary,
                  color: Colors.white,
                  iconSize: 20,
                  onTap: canSend ? onSend : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
