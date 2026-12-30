import 'package:flutter_test/flutter_test.dart';
import 'package:leo_ai_assistant/features/chat/data/services/flutter_tts_service.dart';

void main() {
  group('FlutterTtsService helpers', () {
    test('strips markdown formatting before speaking', () {
      const raw = '**Hello** `world`\n• First item\n- Second item';
      expect(
        FlutterTtsService.cleanForSpeech(raw),
        'Hello world\nFirst item\nSecond item',
      );
    });

    test('maps language codes to TTS locale tags', () {
      expect(FlutterTtsService.resolveLocaleTag('hi'), 'hi-IN');
      expect(FlutterTtsService.resolveLocaleTag('es'), 'es-ES');
      expect(FlutterTtsService.resolveLocaleTag('en'), 'en-US');
      expect(FlutterTtsService.resolveLocaleTag(null), 'en-US');
    });
  });
}
