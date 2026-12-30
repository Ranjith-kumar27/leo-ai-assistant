import 'package:flutter/foundation.dart';
import 'package:leo_ai_assistant/core/result/result.dart';

/// Contract for microphone speech-to-text input.
abstract interface class VoiceInputService {
  bool get isListening;

  Future<Result<bool>> initialize();

  Future<Result<void>> startListening({
    required ValueChanged<String> onTranscript,
    String? localeId,
    VoidCallback? onDone,
  });

  Future<void> stopListening();

  Future<void> cancelListening();
}

/// Contract for text-to-speech playback of Leo replies.
abstract interface class TextToSpeechService {
  bool get isSpeaking;

  Stream<bool> get speakingChanges;

  Future<Result<void>> speak(String text, {String? languageCode});

  Future<void> stop();

  void dispose();
}
