import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/data/chat/model/base_conversation_model.dart';
import '/data/chat/model/base_conversation_participant.dart';
import '/utils/formatters.dart';

/// How a conversation is shown to the person with the given user id.
extension ConversationDisplay on BaseConversationModel {
  BaseConversationParticipant? _other(String? userId) {
    for (final participant in participantData) {
      if (participant.userId != userId) return participant;
    }
    return null;
  }

  String titleFor(String? userId) {
    final name = isGroupChat ? title : _other(userId)?.name;
    return name == null || name.trim().isEmpty ? 'Chat'.tr : name.trim();
  }

  String? avatarFor(String? userId) =>
      isGroupChat ? groupImage : _other(userId)?.profileImage;

  int unreadFor(String? userId) =>
      userId == null ? 0 : findParticipant(userId)?.unreadCount ?? 0;
}

/// "10:30 AM" today, "Yesterday", "Mon" this week, then "12 Dec".
String formatChatTime(DateTime timestamp) {
  final time = timestamp.toLocal();
  final now = DateTime.now();
  final days = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(time.year, time.month, time.day)).inDays;
  if (days <= 0) return formatTime(time);
  if (days == 1) return 'Yesterday'.tr;
  if (days < 7) return DateFormat('EEE').format(time);
  return DateFormat('d MMM').format(time);
}
