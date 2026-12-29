import 'package:equatable/equatable.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/assistant_action.dart';

/// Author role for a chat message.
enum MessageRole {
  user('user'),
  assistant('assistant'),
  system('system');

  const MessageRole(this.id);
  final String id;

  static MessageRole fromId(String? value) {
    return MessageRole.values.firstWhere(
      (role) => role.id == value,
      orElse: () => MessageRole.assistant,
    );
  }
}

/// Delivery lifecycle state of a chat message.
enum MessageStatus {
  streaming('streaming'),
  sent('sent'),
  error('error');

  const MessageStatus(this.id);
  final String id;

  static MessageStatus fromId(String? value) {
    return MessageStatus.values.firstWhere(
      (status) => status.id == value,
      orElse: () => MessageStatus.sent,
    );
  }
}

/// Immutable chat message entity.
final class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
    this.status = MessageStatus.sent,
    this.providerLabel,
    this.actionBadges = const <ExecutedActionBadge>[],
  });

  final String id;
  final MessageRole role;
  final String content;
  final DateTime createdAt;
  final MessageStatus status;
  final String? providerLabel;
  final List<ExecutedActionBadge> actionBadges;

  bool get isUser => role == MessageRole.user;
  bool get isAssistant => role == MessageRole.assistant;
  bool get isError => status == MessageStatus.error;

  ChatMessage copyWith({
    String? content,
    MessageStatus? status,
    String? providerLabel,
    List<ExecutedActionBadge>? actionBadges,
  }) {
    return ChatMessage(
      id: id,
      role: role,
      content: content ?? this.content,
      createdAt: createdAt,
      status: status ?? this.status,
      providerLabel: providerLabel ?? this.providerLabel,
      actionBadges: actionBadges ?? this.actionBadges,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    role,
    content,
    createdAt,
    status,
    providerLabel,
    actionBadges,
  ];
}
