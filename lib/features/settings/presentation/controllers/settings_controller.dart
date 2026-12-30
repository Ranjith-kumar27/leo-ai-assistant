import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/di/providers.dart';
import 'package:leo_ai_assistant/features/settings/domain/entities/assistant_settings.dart';

/// Manages Leo user preferences and encrypted provider API keys.
final class SettingsController extends Notifier<AssistantSettings> {
  @override
  AssistantSettings build() {
    return ref.watch(settingsRepositoryProvider).loadSettings();
  }

  Future<Result<void>> completeOnboarding({
    required String userName,
    required AiProvider provider,
  }) {
    final trimmedName = userName.trim();
    final updated = state.copyWith(
      userName: trimmedName.isEmpty ? 'Friend' : trimmedName,
      provider: provider,
      hasCompletedOnboarding: true,
    );
    return _persist(updated);
  }

  Future<Result<void>> updateUserName(String userName) {
    final trimmed = userName.trim();
    return _persist(
      state.copyWith(userName: trimmed.isEmpty ? 'Friend' : trimmed),
    );
  }

  Future<Result<void>> setProvider(AiProvider provider) {
    return _persist(state.copyWith(provider: provider));
  }

  Future<Result<void>> setThemePreference(ThemePreference preference) {
    return _persist(state.copyWith(themePreference: preference));
  }

  Future<Result<void>> setAutoCreateActions(bool enabled) {
    return _persist(state.copyWith(autoCreateActions: enabled));
  }

  Future<Result<void>> setLanguage(AppLanguage language) {
    return _persist(state.copyWith(language: language));
  }

  Future<Result<void>> setStreamResponses(bool enabled) {
    return _persist(state.copyWith(streamResponses: enabled));
  }

  Future<Result<void>> setAutoSpeakReplies(bool enabled) {
    return _persist(state.copyWith(autoSpeakReplies: enabled));
  }

  Future<Result<void>> setTaskRemindersEnabled(bool enabled) {
    return _persist(state.copyWith(taskRemindersEnabled: enabled));
  }

  Future<Result<void>> updateModels({
    String? geminiModel,
    String? openAiModel,
  }) {
    return _persist(
      state.copyWith(
        geminiModel: (geminiModel != null && geminiModel.trim().isNotEmpty)
            ? geminiModel.trim()
            : state.geminiModel,
        openAiModel: (openAiModel != null && openAiModel.trim().isNotEmpty)
            ? openAiModel.trim()
            : state.openAiModel,
      ),
    );
  }

  Future<Result<String?>> readApiKey(AiProvider provider) {
    return ref.read(settingsRepositoryProvider).readApiKey(provider);
  }

  Future<Result<void>> saveApiKey(AiProvider provider, String apiKey) {
    return ref.read(settingsRepositoryProvider).saveApiKey(provider, apiKey);
  }

  Future<Result<void>> deleteApiKey(AiProvider provider) {
    return ref.read(settingsRepositoryProvider).deleteApiKey(provider);
  }

  Future<Result<void>> _persist(AssistantSettings next) async {
    final previous = state;
    state = next;
    final result = await ref
        .read(settingsRepositoryProvider)
        .saveSettings(next);
    if (result.isFailure) {
      // Roll back optimistic state update if persistence failed.
      state = previous;
    }
    return result;
  }
}

final settingsControllerProvider =
    NotifierProvider<SettingsController, AssistantSettings>(
      SettingsController.new,
    );
