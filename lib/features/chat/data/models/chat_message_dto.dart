import 'package:leo_ai_assistant/features/chat/domain/entities/assistant_action.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/chat_message.dart';

/// Defensive JSON mapper for [ChatMessage].
abstract final class ChatMessageDto {
  static Map<String, Object?> toJson(ChatMessage message) => <String, Object?>{
    'id': message.id,
    'role': message.role.id,
    'content': message.content,
    'createdAt': message.createdAt.toIso8601String(),
    'status': message.status.id,
    'providerLabel': message.providerLabel,
    'actionBadges': message.actionBadges
        .map((badge) => badge.toJson())
        .toList(growable: false),
  };

  static ChatMessage? fromJson(Map<String, Object?> json) {
    final id = json['id'] as String?;
    final content = json['content'] as String?;
    if (id == null || id.isEmpty || content == null) {
      return null;
    }

    final createdAt =
        DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
        DateTime.now();
    final rawBadges = json['actionBadges'];
    final badges = rawBadges is List
        ? rawBadges
              .whereType<Map<dynamic, dynamic>>()
              .map(
                (item) =>
                    ExecutedActionBadge.fromJson(item.cast<String, Object?>()),
              )
              .whereType<ExecutedActionBadge>()
              .toList(growable: false)
        : const <ExecutedActionBadge>[];

    return ChatMessage(
      id: id,
      role: MessageRole.fromId(json['role'] as String?),
      content: content,
      createdAt: createdAt,
      status: MessageStatus.fromId(json['status'] as String?),
      providerLabel: json['providerLabel'] as String?,
      actionBadges: badges,
    );
  }
}
