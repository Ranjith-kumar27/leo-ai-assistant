import 'package:leo_ai_assistant/core/config/app_config.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/errors/app_exception.dart';
import 'package:leo_ai_assistant/core/network/api_client.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/features/chat/data/services/action_intent_parser.dart';
import 'package:leo_ai_assistant/features/chat/data/services/ai_error_mapper.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/assistant_action.dart';
import 'package:leo_ai_assistant/features/chat/domain/services/ai_assistant_service.dart';

/// Google Gemini `generateContent` REST API implementation of [AiAssistantService].
final class GeminiAiService implements AiAssistantService {
  GeminiAiService({required this._apiClient, required this._config});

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
            message: 'Add your Google Gemini API key in Settings, or switch to Leo Local.',
          ),
        ),
      );
    }

    final model = (context.model?.trim().isNotEmpty ?? false)
        ? context.model!.trim()
        : _config.defaultGeminiModel;

    final uri = Uri.parse(
      '${_config.geminiBaseUrl}/models/$model:generateContent',
    );

    final recentHistory =
        context.history.length > AppConstants.maxContextMessages
        ? context.history.sublist(
            context.history.length - AppConstants.maxContextMessages,
          )
        : context.history;

    final contents = <Map<String, Object?>>[
      for (final message in recentHistory)
        if (!message.isError)
          <String, Object?>{
            'role': message.isUser ? 'user' : 'model',
            'parts': <Map<String, String>>[
              <String, String>{'text': message.content},
            ],
          },
      <String, Object?>{
        'role': 'user',
        'parts': <Map<String, String>>[
          <String, String>{'text': prompt},
        ],
      },
    ];

    final systemContext = _buildSystemInstruction(context);

    try {
      final response = await _apiClient.postJson(
        uri: uri,
        headers: <String, String>{
          // Header-based API key avoids leaking secrets inside URL logs.
          'x-goog-api-key': apiKey,
        },
        body: <String, Object?>{
          'systemInstruction': <String, Object?>{
            'parts': <Map<String, String>>[
              <String, String>{'text': systemContext},
            ],
          },
          'contents': contents,
          'generationConfig': const <String, Object?>{
            'temperature': 0.6,
            'maxOutputTokens': 1024,
          },
        },
      );

      final text = _extractText(response);
      if (text == null || text.trim().isEmpty) {
        return Err<AssistantReply>(
          AiErrorMapper.map(
            const AiProviderException(
              message: 'Gemini returned an empty response. Please try again.',
            ),
          ),
        );
      }

      final parsedAction = ActionIntentParser.parse(prompt, now: context.now);
      return Success<AssistantReply>(
        AssistantReply(
          text: text.trim(),
          providerLabel: 'Gemini · $model',
          actions: parsedAction != null
              ? <AssistantAction>[parsedAction]
              : const <AssistantAction>[],
        ),
      );
    } catch (error) {
      return Err<AssistantReply>(AiErrorMapper.map(error));
    }
  }

  String _buildSystemInstruction(AssistantContext context) {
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

  String? _extractText(Map<String, Object?> response) {
    final candidates = response['candidates'];
    if (candidates is! List || candidates.isEmpty) return null;
    final first = candidates.first;
    if (first is! Map) return null;
    final content = first['content'];
    if (content is! Map) return null;
    final parts = content['parts'];
    if (parts is! List || parts.isEmpty) return null;

    final buffer = StringBuffer();
    for (final part in parts) {
      if (part is Map && part['text'] is String) {
        buffer.write(part['text'] as String);
      }
    }
    return buffer.toString();
  }
}
