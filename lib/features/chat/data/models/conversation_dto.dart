import 'package:leo_ai_assistant/features/chat/data/models/chat_message_dto.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/chat_message.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/conversation.dart';

/// Defensive JSON mapper for [Conversation].
abstract final class ConversationDto {
  static Map<String, Object?> toJson(Conversation conversation) =>
      <String, Object?>{
        'id': conversation.id,
        'title': conversation.title,
        'createdAt': conversation.createdAt.toIso8601String(),
        'updatedAt': conversation.updatedAt.toIso8601String(),
        'messages': conversation.messages
            .map(ChatMessageDto.toJson)
            .toList(growable: false),
      };

  static Conversation? fromJson(Map<String, Object?> json) {
    final id = json['id'] as String?;
    final title = (json['title'] as String?)?.trim();
    if (id == null || id.isEmpty) {
      return null;
    }

    final createdAt =
        DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
        DateTime.now();
    final updatedAt =
        DateTime.tryParse((json['updatedAt'] as String?) ?? '') ?? createdAt;

    final rawMessages = json['messages'];
    final messages = rawMessages is List
        ? rawMessages
              .whereType<Map<dynamic, dynamic>>()
              .map(
                (item) => ChatMessageDto.fromJson(item.cast<String, Object?>()),
              )
              .whereType<ChatMessage>()
              .toList(growable: false)
        : const <ChatMessage>[];

    return Conversation(
      id: id,
      title: (title == null || title.isEmpty) ? 'New Chat' : title,
      messages: messages,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
