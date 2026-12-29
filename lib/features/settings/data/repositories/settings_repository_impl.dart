import 'package:leo_ai_assistant/core/config/app_config.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/errors/app_exception.dart';
import 'package:leo_ai_assistant/core/errors/failure.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/core/security/secret_store.dart';
import 'package:leo_ai_assistant/core/storage/local_storage.dart';
import 'package:leo_ai_assistant/features/settings/domain/entities/assistant_settings.dart';
import 'package:leo_ai_assistant/features/settings/domain/repositories/settings_repository.dart';

/// Default implementation storing preferences in [LocalStorage] and API keys
/// inside platform encrypted storage ([SecretStore]).
final class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl({
    required this._localStorage,
    required this._secretStore,
    required this._config,
  });

  final LocalStorage _localStorage;
  final SecretStore _secretStore;
  final AppConfig _config;

  @override
  AssistantSettings loadSettings() {
    final json = _localStorage.getJsonMap(AppConstants.keySettings);
    if (json == null) {
      return AssistantSettings(
        hasCompletedOnboarding: _localStorage.getBool(
          AppConstants.keyOnboardingComplete,
        ),
        geminiModel: _config.defaultGeminiModel,
        openAiModel: _config.defaultOpenAiModel,
      );
    }
    return AssistantSettings.fromJson(json);
  }

  @override
  Future<Result<void>> saveSettings(AssistantSettings settings) async {
    try {
      await _localStorage.setJsonMap(
        AppConstants.keySettings,
        settings.toJson(),
      );
      await _localStorage.setBool(
        AppConstants.keyOnboardingComplete,
        settings.hasCompletedOnboarding,
      );
      return const Success<void>(null);
    } on StorageException catch (error) {
      return Err<void>(StorageFailure(message: error.message));
    } catch (_) {
      return const Err<void>(
        UnexpectedFailure(message: 'Failed to save your settings.'),
      );
    }
  }

  @override
  Future<Result<String?>> readApiKey(AiProvider provider) async {
    final storageKey = _secretKeyFor(provider);
    if (storageKey == null) return const Success<String?>(null);

    try {
      final stored = await _secretStore.read(storageKey);
      if (stored != null && stored.trim().isNotEmpty) {
        return Success<String?>(stored.trim());
      }
      // Fallback to compile-time --dart-define key if provided.
      final fallback = switch (provider) {
        AiProvider.gemini => _config.defaultGeminiApiKey,
        AiProvider.openAi => _config.defaultOpenAiApiKey,
        AiProvider.leoLocal => '',
      };
      return Success<String?>(fallback.isEmpty ? null : fallback);
    } on StorageException catch (error) {
      return Err<String?>(StorageFailure(message: error.message));
    }
  }

  @override
  Future<Result<void>> saveApiKey(AiProvider provider, String apiKey) async {
    final storageKey = _secretKeyFor(provider);
    if (storageKey == null) return const Success<void>(null);

    try {
      await _secretStore.write(key: storageKey, value: apiKey.trim());
      return const Success<void>(null);
    } on StorageException catch (error) {
      return Err<void>(StorageFailure(message: error.message));
    }
  }

  @override
  Future<Result<void>> deleteApiKey(AiProvider provider) async {
    final storageKey = _secretKeyFor(provider);
    if (storageKey == null) return const Success<void>(null);

    try {
      await _secretStore.delete(storageKey);
      return const Success<void>(null);
    } on StorageException catch (error) {
      return Err<void>(StorageFailure(message: error.message));
    }
  }

  String? _secretKeyFor(AiProvider provider) {
    return switch (provider) {
      AiProvider.gemini => AppConstants.secureKeyGemini,
      AiProvider.openAi => AppConstants.secureKeyOpenAi,
      AiProvider.leoLocal => null,
    };
  }
}
