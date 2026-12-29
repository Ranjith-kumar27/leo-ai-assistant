import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/features/settings/domain/entities/assistant_settings.dart';

/// Contract for persisting non-secret preferences and encrypted API keys.
abstract interface class SettingsRepository {
  AssistantSettings loadSettings();
  Future<Result<void>> saveSettings(AssistantSettings settings);

  Future<Result<String?>> readApiKey(AiProvider provider);
  Future<Result<void>> saveApiKey(AiProvider provider, String apiKey);
  Future<Result<void>> deleteApiKey(AiProvider provider);
}
