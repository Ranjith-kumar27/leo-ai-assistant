import 'package:flutter_test/flutter_test.dart';
import 'package:leo_ai_assistant/core/logging/app_logger.dart';

void main() {
  group('AppLogger.redact', () {
    test('redacts OpenAI-style keys', () {
      const raw = 'Error with key sk-proj1234567890abcdef';
      expect(AppLogger.redact(raw), 'Error with key [REDACTED]');
    });

    test('redacts Gemini-style keys', () {
      const raw = 'Request failed for AIzaSyD1234567890abcdefghijk';
      expect(AppLogger.redact(raw), 'Request failed for [REDACTED]');
    });

    test('redacts Bearer tokens', () {
      const raw = 'Authorization: Bearer abc.def.ghi123';
      expect(AppLogger.redact(raw), 'Authorization: [REDACTED]');
    });

    test('leaves normal log messages intact', () {
      const raw = 'POST api.openai.com/v1/chat/completions (attempt 1/3)';
      expect(AppLogger.redact(raw), raw);
    });
  });
}
