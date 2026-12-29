import 'dart:convert';

import 'package:leo_ai_assistant/core/config/app_config.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/errors/app_exception.dart';
import 'package:leo_ai_assistant/core/network/api_client.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/features/chat/data/services/action_intent_parser.dart';
import 'package:leo_ai_assistant/features/chat/data/services/ai_error_mapper.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/assistant_action.dart';
import 'package:leo_ai_assistant/features/chat/domain/services/ai_assistant_service.dart';

/// OpenAI Chat Completions REST and SSE streaming implementation.
final class OpenAiAiService implements StreamingAiAssistantService {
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

    final model = _resolveModel(context);
    final uri = Uri.parse('${_config.openAiBaseUrl}/chat/completions');

    try {
      final response = await _apiClient.postJson(
        uri: uri,
        headers: _headers(apiKey),
        body: _buildBody(
          prompt: prompt,
          context: context,
          model: model,
          stream: false,
        ),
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

  @override
  Stream<Result<AssistantStreamEvent>> streamReply({
    required String prompt,
    required AssistantContext context,
  }) async* {
    final apiKey = context.apiKey?.trim() ?? '';
    if (apiKey.isEmpty) {
      yield Err<AssistantStreamEvent>(
        AiErrorMapper.map(
          const UnauthorizedException(
            message:
                'Add your OpenAI API key in Settings, or switch to Leo Local.',
          ),
        ),
      );
      return;
    }

    final model = _resolveModel(context);
    final uri = Uri.parse('${_config.openAiBaseUrl}/chat/completions');

    final buffer = StringBuffer();
    try {
      final events = _apiClient.postSse(
        uri: uri,
        headers: _headers(apiKey),
        body: _buildBody(
          prompt: prompt,
          context: context,
          model: model,
          stream: true,
        ),
      );

      await for (final data in events) {
        final decoded = jsonDecode(data);
        if (decoded is! Map) continue;
        final chunk = _extractDeltaContent(decoded.cast<String, Object?>());
        if (chunk != null && chunk.isNotEmpty) {
          buffer.write(chunk);
          yield Success<AssistantStreamEvent>(AssistantStreamDelta(chunk));
        }
      }

      final fullText = buffer.toString().trim();
      if (fullText.isEmpty) {
        yield Err<AssistantStreamEvent>(
          AiErrorMapper.map(
            const AiProviderException(
              message: 'OpenAI returned an empty response. Please try again.',
            ),
          ),
        );
        return;
      }

      final parsedAction = ActionIntentParser.parse(prompt, now: context.now);
      yield Success<AssistantStreamEvent>(
        AssistantStreamCompleted(
          AssistantReply(
            text: fullText,
            providerLabel: 'OpenAI · $model',
            actions: parsedAction != null
                ? <AssistantAction>[parsedAction]
                : const <AssistantAction>[],
          ),
        ),
      );
    } catch (error) {
      yield Err<AssistantStreamEvent>(AiErrorMapper.map(error));
    }
  }

  String _resolveModel(AssistantContext context) =>
      (context.model?.trim().isNotEmpty ?? false)
      ? context.model!.trim()
      : _config.defaultOpenAiModel;

  Map<String, String> _headers(String apiKey) => <String, String>{
    'Authorization': 'Bearer $apiKey',
  };

  Map<String, Object?> _buildBody({
    required String prompt,
    required AssistantContext context,
    required String model,
    required bool stream,
  }) {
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

    return <String, Object?>{
      'model': model,
      'messages': messages,
      'temperature': 0.6,
      'max_tokens': 1024,
      if (stream) 'stream': true,
    };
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

  String? _extractDeltaContent(Map<String, Object?> response) {
    final choices = response['choices'];
    if (choices is! List || choices.isEmpty) return null;
    final first = choices.first;
    if (first is! Map) return null;
    final delta = first['delta'];
    if (delta is! Map) return null;
    final content = delta['content'];
    return content is String ? content : null;
  }
}
