import 'package:leo_ai_assistant/core/config/app_config.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/errors/app_exception.dart';
import 'package:leo_ai_assistant/core/network/api_client.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/features/chat/data/services/action_intent_parser.dart';
import 'package:leo_ai_assistant/features/chat/data/services/ai_error_mapper.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/assistant_action.dart';
import 'package:leo_ai_assistant/features/chat/domain/services/ai_assistant_service.dart';

/// OpenAI Chat Completions REST API implementation of [AiAssistantService].
final class OpenAiAiService implements AiAssistantService {
  OpenAiAiService({required this._apiClient, required this._config});

  final ApiClient _apiClient;
  final AppConfig _config;

  @override
  Future<Result<AssistantReply>> generateReply({
    required String prompt,
    required AssistantContext context,
  }) async {
    final apiKey = context.apiKey?.trim() ?? '';
    if (apiKey.isEmpty) {
      return Err<AssistantReply>(
        AiErrorMapper.map(
          const UnauthorizedException(
            message:
                'Add your OpenAI API key in Settings, or switch to Leo Local.',
          ),
        ),
      );
    }

    final model = (context.model?.trim().isNotEmpty ?? false)
        ? context.model!.trim()
        : _config.defaultOpenAiModel;

    final uri = Uri.parse('${_config.openAiBaseUrl}/chat/completions');
    final recentHistory =
        context.history.length > AppConstants.maxContextMessages
        ? context.history.sublist(
            context.history.length - AppConstants.maxContextMessages,
          )
        : context.history;

    final messages = <Map<String, String>>[
      <String, String>{
        'role': 'system',
        'content': _buildSystemMessage(context),
      },
      for (final message in recentHistory)
        if (!message.isError)
          <String, String>{
            'role': message.isUser ? 'user' : 'assistant',
            'content': message.content,
          },
      <String, String>{'role': 'user', 'content': prompt},
    ];

    try {
      final response = await _apiClient.postJson(
        uri: uri,
        headers: <String, String>{'Authorization': 'Bearer $apiKey'},
        body: <String, Object?>{
          'model': model,
          'messages': messages,
          'temperature': 0.6,
          'max_tokens': 1024,
        },
      );

      final text = _extractContent(response);
      if (text == null || text.trim().isEmpty) {
        return Err<AssistantReply>(
          AiErrorMapper.map(
            const AiProviderException(
              message: 'OpenAI returned an empty response. Please try again.',
            ),
          ),
        );
      }

      final parsedAction = ActionIntentParser.parse(prompt, now: context.now);
      return Success<AssistantReply>(
        AssistantReply(
          text: text.trim(),
          providerLabel: 'OpenAI · $model',
          actions: parsedAction != null
              ? <AssistantAction>[parsedAction]
              : const <AssistantAction>[],
        ),
      );
    } catch (error) {
      return Err<AssistantReply>(AiErrorMapper.map(error));
    }
  }

  String _buildSystemMessage(AssistantContext context) {
    final openTasks = context.tasks
        .where((task) => !task.isCompleted)
        .take(10)
        .map((task) => '- [${task.priority.label}] ${task.title}')
        .join('\n');
    return '${AppConstants.leoSystemPrompt}\n'
        'User name: ${context.userName}\n'
        'Current local time: ${context.now.toIso8601String()}\n'
        'Open tasks snapshot:\n'
        '${openTasks.isEmpty ? 'None' : openTasks}';
  }

  String? _extractContent(Map<String, Object?> response) {
    final choices = response['choices'];
    if (choices is! List || choices.isEmpty) return null;
    final first = choices.first;
    if (first is! Map) return null;
    final message = first['message'];
    if (message is! Map) return null;
    final content = message['content'];
    return content is String ? content : null;
  }
}
