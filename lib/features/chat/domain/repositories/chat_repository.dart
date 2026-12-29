import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/conversation.dart';

/// Persistence contract for chat conversation history.
abstract interface class ChatRepository {
  List<Conversation> loadConversations();
  Future<Result<void>> saveConversations(List<Conversation> conversations);
}
