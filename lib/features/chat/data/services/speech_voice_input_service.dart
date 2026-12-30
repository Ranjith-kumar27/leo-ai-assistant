import 'package:flutter/foundation.dart';
import 'package:leo_ai_assistant/core/errors/failure.dart';
import 'package:leo_ai_assistant/core/logging/app_logger.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/features/chat/domain/services/voice_service.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// On-device speech-to-text adapter backed by `speech_to_text`.
final class SpeechVoiceInputService implements VoiceInputService {
  SpeechVoiceInputService({required this._logger, SpeechToText? speechToText})
    : _speech = speechToText ?? SpeechToText();

  final AppLogger _logger;
  final SpeechToText _speech;
  bool _initialized = false;
  VoidCallback? _onDone;

  @override
  bool get isListening => _speech.isListening;

  @override
  Future<Result<bool>> initialize() async {
    if (_initialized) {
      return Success<bool>(_speech.isAvailable);
    }
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            final callback = _onDone;
            _onDone = null;
            callback?.call();
          }
        },
        onError: (error) {
          _logger.warning(
            'SpeechVoiceInputService',
            'STT error: ${error.errorMsg}',
          );
          final callback = _onDone;
          _onDone = null;
          callback?.call();
        },
      );
      _initialized = available;
      return Success<bool>(available);
    } catch (error, stackTrace) {
      _logger.error(
        'SpeechVoiceInputService',
        'Failed to initialize speech recognition',
        error: error,
        stackTrace: stackTrace,
      );
      return const Err<bool>(
        UnexpectedFailure(
          message:
              'Microphone speech recognition is unavailable on this device.',
        ),
      );
    }
  }

  @override
  Future<Result<void>> startListening({
    required ValueChanged<String> onTranscript,
    String? localeId,
    VoidCallback? onDone,
  }) async {
    final initResult = await initialize();
    final available = initResult.valueOrNull ?? false;
    if (!available) {
      return Err<void>(
        initResult.failureOrNull ??
            const ValidationFailure(
              message:
                  'Allow microphone permission to use voice input with Leo.',
            ),
      );
    }

    _onDone = onDone;
    try {
      await _speech.listen(
        onResult: (result) {
          onTranscript(result.recognizedWords);
        },
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          localeId: localeId,
          listenFor: const Duration(seconds: 60),
          pauseFor: const Duration(seconds: 4),
        ),
      );
      return const Success<void>(null);
    } catch (error, stackTrace) {
      _onDone = null;
      _logger.error(
        'SpeechVoiceInputService',
        'Failed to start listening',
        error: error,
        stackTrace: stackTrace,
      );
      return const Err<void>(
        UnexpectedFailure(
          message: 'Could not start voice input. Please try again.',
        ),
      );
    }
  }

  @override
  Future<void> stopListening() async {
    _onDone = null;
    try {
      if (_speech.isListening) {
        await _speech.stop();
      }
    } catch (_) {}
  }

  @override
  Future<void> cancelListening() async {
    _onDone = null;
    try {
      if (_speech.isListening) {
        await _speech.cancel();
      }
    } catch (_) {}
  }
}
