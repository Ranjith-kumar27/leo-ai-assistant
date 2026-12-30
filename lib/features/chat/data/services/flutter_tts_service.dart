import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:leo_ai_assistant/core/errors/failure.dart';
import 'package:leo_ai_assistant/core/logging/app_logger.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/features/chat/domain/services/voice_service.dart';

/// On-device text-to-speech adapter backed by `flutter_tts`.
final class FlutterTtsService implements TextToSpeechService {
  FlutterTtsService({required this._logger, FlutterTts? tts})
    : _tts = tts ?? FlutterTts() {
    _tts.setCompletionHandler(() => _setSpeaking(false));
    _tts.setCancelHandler(() => _setSpeaking(false));
    _tts.setErrorHandler((_) => _setSpeaking(false));
  }

  final AppLogger _logger;
  final FlutterTts _tts;
  final StreamController<bool> _speakingController =
      StreamController<bool>.broadcast();
  bool _isSpeaking = false;

  @override
  bool get isSpeaking => _isSpeaking;

  @override
  Stream<bool> get speakingChanges => _speakingController.stream;

  void _setSpeaking(bool speaking) {
    _isSpeaking = speaking;
    if (!_speakingController.isClosed) {
      _speakingController.add(speaking);
    }
  }

  /// Strips lightweight markdown markers so spoken audio reads naturally.
  static String cleanForSpeech(String rawText) {
    return rawText
        .replaceAllMapped(
          RegExp(r'\*\*(.+?)\*\*'),
          (match) => match.group(1) ?? '',
        )
        .replaceAllMapped(RegExp(r'`([^`]+)`'), (match) => match.group(1) ?? '')
        .replaceAll(RegExp(r'^[•\-\*]\s+', multiLine: true), '')
        .trim();
  }

  static String resolveLocaleTag(String? languageCode) {
    return switch (languageCode) {
      'hi' => 'hi-IN',
      'es' => 'es-ES',
      _ => 'en-US',
    };
  }

  @override
  Future<Result<void>> speak(String text, {String? languageCode}) async {
    final cleaned = cleanForSpeech(text);
    if (cleaned.isEmpty) {
      return const Success<void>(null);
    }
    try {
      await _tts.stop();
      await _tts.setLanguage(resolveLocaleTag(languageCode));
      await _tts.setSpeechRate(0.5);
      await _tts.setPitch(1.0);
      _setSpeaking(true);
      await _tts.speak(cleaned);
      return const Success<void>(null);
    } catch (error, stackTrace) {
      _setSpeaking(false);
      _logger.error(
        'FlutterTtsService',
        'Failed to speak text',
        error: error,
        stackTrace: stackTrace,
      );
      return const Err<void>(
        UnexpectedFailure(
          message: 'Text-to-speech playback is unavailable on this device.',
        ),
      );
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
    _setSpeaking(false);
  }

  @override
  void dispose() {
    unawaited(_speakingController.close());
  }
}
