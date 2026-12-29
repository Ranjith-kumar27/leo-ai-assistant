import 'package:equatable/equatable.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/chat_message.dart';

/// Immutable conversation thread containing ordered [ChatMessage] entries.
final class Conversation extends Equatable {
  const Conversation({
    required this.id,
    required this.title,
    required this.messages,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final List<ChatMessage> messages;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get preview {
    if (messages.isEmpty) return 'New conversation with Leo';
    final last = messages.last.content.replaceAll('\n', ' ').trim();
    return last.length <= 72 ? last : '${last.substring(0, 72)}...';
  }

  Conversation copyWith({
    String? title,
    List<ChatMessage>? messages,
    DateTime? updatedAt,
  }) {
    return Conversation(
      id: id,
      title: title ?? this.title,
      messages: messages ?? this.messages,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    title,
    messages,
    createdAt,
    updatedAt,
  ];
}
