import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leo_ai_assistant/di/providers.dart';
import 'package:leo_ai_assistant/features/settings/presentation/controllers/settings_controller.dart';

/// Immutable state for microphone voice input and spoken reply playback.
final class VoiceState extends Equatable {
  const VoiceState({
    this.isListening = false,
    this.activeSpeakingMessageId,
    this.errorMessage,
  });

  final bool isListening;
  final String? activeSpeakingMessageId;
  final String? errorMessage;

  bool isSpeakingMessage(String messageId) =>
      activeSpeakingMessageId == messageId;

  VoiceState copyWith({
    bool? isListening,
    String? activeSpeakingMessageId,
    bool clearSpeakingMessage = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VoiceState(
      isListening: isListening ?? this.isListening,
      activeSpeakingMessageId: clearSpeakingMessage
          ? null
          : (activeSpeakingMessageId ?? this.activeSpeakingMessageId),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    isListening,
    activeSpeakingMessageId,
    errorMessage,
  ];
}

/// Coordinates on-device STT dictation and TTS playback for Leo Chat.
final class VoiceController extends Notifier<VoiceState> {
  StreamSubscription<bool>? _speakingSub;

  @override
  VoiceState build() {
    final tts = ref.watch(textToSpeechServiceProvider);
    _speakingSub = tts.speakingChanges.listen((isSpeaking) {
      if (!isSpeaking && state.activeSpeakingMessageId != null) {
        state = state.copyWith(clearSpeakingMessage: true);
      }
    });
    ref.onDispose(() {
      unawaited(_speakingSub?.cancel());
    });
    return const VoiceState();
  }

  Future<void> toggleListening({
    required void Function(String transcript) onTranscript,
  }) async {
    final stt = ref.read(voiceInputServiceProvider);
    if (state.isListening) {
      await stt.stopListening();
      state = state.copyWith(isListening: false, clearError: true);
      return;
    }

    // Stop active TTS playback so the mic does not record Leo's own voice.
    if (state.activeSpeakingMessageId != null) {
      await stopSpeaking();
    }

    final localeCode = ref.read(settingsControllerProvider).language.locale;
    final sttLocale = switch (localeCode?.languageCode) {
      'hi' => 'hi_IN',
      'es' => 'es_ES',
      _ => null,
    };

    state = state.copyWith(isListening: true, clearError: true);
    final result = await stt.startListening(
      onTranscript: onTranscript,
      localeId: sttLocale,
      onDone: () {
        if (state.isListening) {
          state = state.copyWith(isListening: false);
        }
      },
    );
    result.fold(
      onSuccess: (_) {},
      onFailure: (failure) {
        state = state.copyWith(
          isListening: false,
          errorMessage: failure.message,
        );
      },
    );
  }

  Future<void> stopListening() async {
    await ref.read(voiceInputServiceProvider).stopListening();
    state = state.copyWith(isListening: false);
  }

  Future<void> toggleSpeakMessage({
    required String messageId,
    required String text,
  }) async {
    if (state.isSpeakingMessage(messageId)) {
      await stopSpeaking();
      return;
    }
    await speakMessage(messageId: messageId, text: text);
  }

  Future<void> speakMessage({
    required String messageId,
    required String text,
  }) async {
    final tts = ref.read(textToSpeechServiceProvider);
    final langCode = ref
        .read(settingsControllerProvider)
        .language
        .locale
        ?.languageCode;
    state = state.copyWith(
      activeSpeakingMessageId: messageId,
      clearError: true,
    );
    final result = await tts.speak(text, languageCode: langCode);
    result.fold(
      onSuccess: (_) {},
      onFailure: (failure) {
        state = state.copyWith(
          clearSpeakingMessage: true,
          errorMessage: failure.message,
        );
      },
    );
  }

  Future<void> stopSpeaking() async {
    await ref.read(textToSpeechServiceProvider).stop();
    state = state.copyWith(clearSpeakingMessage: true);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final voiceControllerProvider = NotifierProvider<VoiceController, VoiceState>(
  VoiceController.new,
);
