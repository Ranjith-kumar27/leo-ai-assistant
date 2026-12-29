import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/assistant_action.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/chat_message.dart';
import 'package:leo_ai_assistant/features/notes/domain/entities/note_item.dart';
import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';

/// Context snapshot injected into Leo before generating a response.
final class AssistantContext {
  const AssistantContext({
    required this.userName,
    required this.history,
    required this.tasks,
    required this.notes,
    required this.now,
    this.apiKey,
    this.model,
  });

  final String userName;
  final List<ChatMessage> history;
  final List<TaskItem> tasks;
  final List<NoteItem> notes;
  final DateTime now;
  final String? apiKey;
  final String? model;
}

/// Response returned by any [AiAssistantService] provider implementation.
final class AssistantReply {
  const AssistantReply({
    required this.text,
    required this.providerLabel,
    this.actions = const <AssistantAction>[],
  });

  final String text;
  final String providerLabel;
  final List<AssistantAction> actions;
}

/// Strategy contract implemented by Leo Local, Gemini, and OpenAI engines.
abstract interface class AiAssistantService {
  Future<Result<AssistantReply>> generateReply({
    required String prompt,
    required AssistantContext context,
  });
}
