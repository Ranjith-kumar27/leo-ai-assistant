import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/errors/app_exception.dart';
import 'package:leo_ai_assistant/core/errors/failure.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/core/storage/local_storage.dart';
import 'package:leo_ai_assistant/features/chat/data/models/conversation_dto.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/conversation.dart';
import 'package:leo_ai_assistant/features/chat/domain/repositories/chat_repository.dart';

/// Local persistence implementation of [ChatRepository].
final class ChatRepositoryImpl implements ChatRepository {
  ChatRepositoryImpl({required this._localStorage});

  final LocalStorage _localStorage;

  @override
  List<Conversation> loadConversations() {
    final raw = _localStorage.getJsonList(AppConstants.keyConversations);
    final items = raw
        .map(ConversationDto.fromJson)
        .whereType<Conversation>()
        .toList();
    items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return List<Conversation>.unmodifiable(items);
  }

  @override
  Future<Result<void>> saveConversations(
    List<Conversation> conversations,
  ) async {
    try {
      final capped = conversations
          .take(AppConstants.maxConversationsStored)
          .map(ConversationDto.toJson)
          .toList(growable: false);
      await _localStorage.setJsonList(AppConstants.keyConversations, capped);
      return const Success<void>(null);
    } on StorageException catch (error) {
      return Err<void>(StorageFailure(message: error.message));
    } catch (_) {
      return const Err<void>(
        UnexpectedFailure(message: 'Could not save conversation history.'),
      );
    }
  }
}
