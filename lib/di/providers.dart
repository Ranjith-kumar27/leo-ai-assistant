import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:leo_ai_assistant/core/config/app_config.dart';
import 'package:leo_ai_assistant/core/logging/app_logger.dart';
import 'package:leo_ai_assistant/core/network/api_client.dart';
import 'package:leo_ai_assistant/core/security/secret_store.dart';
import 'package:leo_ai_assistant/core/storage/local_storage.dart';
import 'package:leo_ai_assistant/core/utils/id_generator.dart';
import 'package:leo_ai_assistant/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:leo_ai_assistant/features/chat/data/services/flutter_tts_service.dart';
import 'package:leo_ai_assistant/features/chat/data/services/gemini_ai_service.dart';
import 'package:leo_ai_assistant/features/chat/data/services/leo_local_ai_service.dart';
import 'package:leo_ai_assistant/features/chat/data/services/openai_ai_service.dart';
import 'package:leo_ai_assistant/features/chat/data/services/speech_voice_input_service.dart';
import 'package:leo_ai_assistant/features/chat/domain/repositories/chat_repository.dart';
import 'package:leo_ai_assistant/features/chat/domain/services/ai_assistant_service.dart';
import 'package:leo_ai_assistant/features/chat/domain/services/voice_service.dart';
import 'package:leo_ai_assistant/features/notes/data/repositories/note_repository_impl.dart';
import 'package:leo_ai_assistant/features/notes/domain/repositories/note_repository.dart';
import 'package:leo_ai_assistant/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:leo_ai_assistant/features/settings/domain/entities/assistant_settings.dart';
import 'package:leo_ai_assistant/features/settings/domain/repositories/settings_repository.dart';
import 'package:leo_ai_assistant/features/sync/data/services/firebase_rest_sync_backend.dart';
import 'package:leo_ai_assistant/features/sync/data/services/sync_encryption_service.dart';
import 'package:leo_ai_assistant/features/sync/domain/services/cloud_sync_backend.dart';
import 'package:leo_ai_assistant/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:leo_ai_assistant/features/tasks/data/services/local_notification_reminder_service.dart';
import 'package:leo_ai_assistant/features/tasks/domain/repositories/task_repository.dart';
import 'package:leo_ai_assistant/features/tasks/domain/services/task_reminder_service.dart';

final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});

final loggerProvider = Provider<AppLogger>((ref) {
  final config = ref.watch(appConfigProvider);
  return AppLogger(enabled: config.enableVerboseLogging);
});

final idGeneratorProvider = Provider<IdGenerator>((ref) {
  return const UuidGenerator();
});

/// Must be overridden inside `ProviderScope` at startup with an initialized
/// [SharedPrefsLocalStorage] instance (or an in-memory fake in tests).
final localStorageProvider = Provider<LocalStorage>((ref) {
  throw UnimplementedError(
    'localStorageProvider must be overridden before use.',
  );
});

final secretStoreProvider = Provider<SecretStore>((ref) {
  return SecureSecretStore();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final config = ref.watch(appConfigProvider);
  final logger = ref.watch(loggerProvider);
  final client = ApiClient(
    httpClient: http.Client(),
    logger: logger,
    timeout: config.requestTimeout,
    maxRetries: config.maxRetries,
  );
  ref.onDispose(client.dispose);
  return client;
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepositoryImpl(
    localStorage: ref.watch(localStorageProvider),
    secretStore: ref.watch(secretStoreProvider),
    config: ref.watch(appConfigProvider),
  );
});

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepositoryImpl(localStorage: ref.watch(localStorageProvider));
});

final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepositoryImpl(localStorage: ref.watch(localStorageProvider));
});

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepositoryImpl(localStorage: ref.watch(localStorageProvider));
});

final leoLocalAiServiceProvider = Provider<AiAssistantService>((ref) {
  return const LeoLocalAiService();
});

final geminiAiServiceProvider = Provider<AiAssistantService>((ref) {
  return GeminiAiService(
    apiClient: ref.watch(apiClientProvider),
    config: ref.watch(appConfigProvider),
  );
});

final openAiAiServiceProvider = Provider<AiAssistantService>((ref) {
  return OpenAiAiService(
    apiClient: ref.watch(apiClientProvider),
    config: ref.watch(appConfigProvider),
  );
});

/// Resolves the concrete [AiAssistantService] for the chosen [AiProvider].
final aiServiceResolverProvider =
    Provider<AiAssistantService Function(AiProvider)>((ref) {
      return (AiProvider provider) {
        return switch (provider) {
          AiProvider.leoLocal => ref.read(leoLocalAiServiceProvider),
          AiProvider.gemini => ref.read(geminiAiServiceProvider),
          AiProvider.openAi => ref.read(openAiAiServiceProvider),
        };
      };
    });

final voiceInputServiceProvider = Provider<VoiceInputService>((ref) {
  return SpeechVoiceInputService(logger: ref.watch(loggerProvider));
});

final textToSpeechServiceProvider = Provider<TextToSpeechService>((ref) {
  final service = FlutterTtsService(logger: ref.watch(loggerProvider));
  ref.onDispose(service.dispose);
  return service;
});

final taskReminderServiceProvider = Provider<TaskReminderService>((ref) {
  return LocalNotificationReminderService(logger: ref.watch(loggerProvider));
});

final syncEncryptionServiceProvider = Provider<SyncEncryptionService>((ref) {
  return SyncEncryptionService();
});

final cloudSyncBackendProvider = Provider<CloudSyncBackend>((ref) {
  return FirebaseRestSyncBackend(
    config: ref.watch(appConfigProvider),
    secretStore: ref.watch(secretStoreProvider),
    logger: ref.watch(loggerProvider),
  );
});

/// Clock abstraction for deterministic testing of time-dependent logic.
final clockProvider = Provider<DateTime Function()>((ref) {
  return DateTime.now;
});
