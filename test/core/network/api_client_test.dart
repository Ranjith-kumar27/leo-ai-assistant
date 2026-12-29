import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:leo_ai_assistant/core/errors/app_exception.dart';
import 'package:leo_ai_assistant/core/logging/app_logger.dart';
import 'package:leo_ai_assistant/core/network/api_client.dart';
import 'package:mocktail/mocktail.dart';

class MockHttpClient extends Mock implements http.Client {}

void main() {
  late MockHttpClient httpClient;
  late ApiClient apiClient;

  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.com'));
  });

  setUp(() {
    httpClient = MockHttpClient();
    apiClient = ApiClient(
      httpClient: httpClient,
      logger: AppLogger(enabled: false),
      timeout: const Duration(seconds: 2),
      maxRetries: 2,
      baseRetryDelay: const Duration(milliseconds: 1),
    );
  });

  group('ApiClient.postJson', () {
    test('returns decoded JSON on 200 OK', () async {
      when(
        () => httpClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((_) async => http.Response(jsonEncode({'ok': true}), 200));

      final result = await apiClient.postJson(
        uri: Uri.parse('https://api.example.com/test'),
        headers: const <String, String>{},
        body: const <String, Object?>{'hello': 'leo'},
      );

      expect(result['ok'], isTrue);
    });

    test('throws UnauthorizedException without retrying on 401', () async {
      when(
        () => httpClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            'error': {'message': 'Bad key sk-1234567890abcdef'},
          }),
          401,
        ),
      );

      await expectLater(
        () => apiClient.postJson(
          uri: Uri.parse('https://api.example.com/test'),
          headers: const <String, String>{},
          body: const <String, Object?>{},
        ),
        throwsA(
          isA<UnauthorizedException>().having(
            (e) => e.message,
            'redacted message',
            contains('[REDACTED]'),
          ),
        ),
      );

      verify(
        () => httpClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).called(1);
    });

    test('retries transient 500 error and succeeds', () async {
      var calls = 0;
      when(
        () => httpClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((_) async {
        calls++;
        if (calls == 1) {
          return http.Response('server error', 500);
        }
        return http.Response(jsonEncode({'recovered': true}), 200);
      });

      final result = await apiClient.postJson(
        uri: Uri.parse('https://api.example.com/test'),
        headers: const <String, String>{},
        body: const <String, Object?>{},
      );

      expect(result['recovered'], isTrue);
      expect(calls, 2);
    });

    test('throws RateLimitException after exhausting retries on 429', () async {
      when(
        () => httpClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            'error': {'message': 'Too many requests'},
          }),
          429,
        ),
      );

      await expectLater(
        () => apiClient.postJson(
          uri: Uri.parse('https://api.example.com/test'),
          headers: const <String, String>{},
          body: const <String, Object?>{},
        ),
        throwsA(isA<RateLimitException>()),
      );

      verify(
        () => httpClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).called(3);
    });
  });
}
