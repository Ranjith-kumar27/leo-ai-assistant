import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:leo_ai_assistant/core/config/app_config.dart';
import 'package:leo_ai_assistant/core/errors/failure.dart';
import 'package:leo_ai_assistant/core/logging/app_logger.dart';
import 'package:leo_ai_assistant/core/network/api_client.dart';
import 'package:leo_ai_assistant/features/chat/data/services/gemini_ai_service.dart';
import 'package:leo_ai_assistant/features/chat/data/services/openai_ai_service.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/chat_message.dart';
import 'package:leo_ai_assistant/features/chat/domain/services/ai_assistant_service.dart';
import 'package:leo_ai_assistant/features/notes/domain/entities/note_item.dart';
import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';
import 'package:mocktail/mocktail.dart';

class MockHttpClient extends Mock implements http.Client {}

void main() {
  late MockHttpClient httpClient;
  late ApiClient apiClient;
  late AppConfig config;
  final fixedNow = DateTime(2026, 12, 29, 11, 0);

  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.com'));
  });

  setUp(() {
    httpClient = MockHttpClient();
    apiClient = ApiClient(
      httpClient: httpClient,
      logger: AppLogger(enabled: false),
      maxRetries: 0,
    );
    config = const AppConfig(
      environment: AppEnvironment.dev,
      appName: 'Leo',
      assistantName: 'Leo',
      requestTimeout: Duration(seconds: 5),
      maxRetries: 0,
      enableVerboseLogging: false,
    );
  });

  AssistantContext buildContext({String? apiKey}) => AssistantContext(
    userName: 'Ranjith',
    history: const <ChatMessage>[],
    tasks: const <TaskItem>[],
    notes: const <NoteItem>[],
    now: fixedNow,
    apiKey: apiKey,
  );

  group('GeminiAiService', () {
    test('returns AuthFailure when API key is missing', () async {
      final service = GeminiAiService(apiClient: apiClient, config: config);
      final result = await service.generateReply(
        prompt: 'Hello',
        context: buildContext(apiKey: ''),
      );

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull, isA<AuthFailure>());
    });

    test('authenticates with x-goog-api-key header and parses text', () async {
      Map<String, String>? capturedHeaders;
      Uri? capturedUri;

      when(
        () => httpClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((invocation) async {
        capturedUri = invocation.positionalArguments.first as Uri;
        capturedHeaders =
            invocation.namedArguments[#headers] as Map<String, String>;
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Hello from Gemini!'},
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final service = GeminiAiService(apiClient: apiClient, config: config);
      final result = await service.generateReply(
        prompt: 'Hi',
        context: buildContext(apiKey: 'AIzaTestKey1234567890'),
      );

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull!.text, 'Hello from Gemini!');
      expect(capturedHeaders?['x-goog-api-key'], 'AIzaTestKey1234567890');
      expect(capturedUri.toString(), isNot(contains('key=')));
    });
  });

  group('OpenAiAiService', () {
    test('returns AuthFailure when API key is missing', () async {
      final service = OpenAiAiService(apiClient: apiClient, config: config);
      final result = await service.generateReply(
        prompt: 'Hello',
        context: buildContext(),
      );

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull, isA<AuthFailure>());
    });

    test('authenticates with Bearer header and parses message', () async {
      Map<String, String>? capturedHeaders;

      when(
        () => httpClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((invocation) async {
        capturedHeaders =
            invocation.namedArguments[#headers] as Map<String, String>;
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': 'Hello from OpenAI!'},
              },
            ],
          }),
          200,
        );
      });

      final service = OpenAiAiService(apiClient: apiClient, config: config);
      final result = await service.generateReply(
        prompt: 'Hi',
        context: buildContext(apiKey: 'sk-test1234567890abcdef'),
      );

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull!.text, 'Hello from OpenAI!');
      expect(
        capturedHeaders?['Authorization'],
        'Bearer sk-test1234567890abcdef',
      );
    });
  });
}
