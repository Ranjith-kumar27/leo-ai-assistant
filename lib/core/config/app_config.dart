/// Build-time environment configuration supplied via `--dart-define`.
enum AppEnvironment {
  dev,
  staging,
  prod;

  static AppEnvironment fromName(String value) {
    return switch (value.toLowerCase()) {
      'prod' || 'production' => AppEnvironment.prod,
      'staging' => AppEnvironment.staging,
      _ => AppEnvironment.dev,
    };
  }
}

/// Immutable application configuration injected at startup.
final class AppConfig {
  const AppConfig({
    required this.environment,
    required this.appName,
    required this.assistantName,
    required this.requestTimeout,
    required this.maxRetries,
    required this.enableVerboseLogging,
    this.defaultGeminiApiKey = '',
    this.defaultOpenAiApiKey = '',
    this.openAiBaseUrl = 'https://api.openai.com/v1',
    this.geminiBaseUrl = 'https://generativelanguage.googleapis.com/v1beta',
    this.defaultOpenAiModel = 'gpt-4o-mini',
    this.defaultGeminiModel = 'gemini-2.0-flash',
    this.firebaseProjectId = '',
    this.firebaseApiKey = '',
  });

  /// Constructs configuration from `--dart-define` compile-time values.
  factory AppConfig.fromEnvironment() {
    const envName = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
    final env = AppEnvironment.fromName(envName);

    return AppConfig(
      environment: env,
      appName: 'Leo',
      assistantName: 'Leo',
      requestTimeout: const Duration(seconds: 30),
      maxRetries: 2,
      enableVerboseLogging: env != AppEnvironment.prod,
      defaultGeminiApiKey: const String.fromEnvironment('GEMINI_API_KEY'),
      defaultOpenAiApiKey: const String.fromEnvironment('OPENAI_API_KEY'),
      openAiBaseUrl: const String.fromEnvironment(
        'OPENAI_BASE_URL',
        defaultValue: 'https://api.openai.com/v1',
      ),
      geminiBaseUrl: const String.fromEnvironment(
        'GEMINI_BASE_URL',
        defaultValue: 'https://generativelanguage.googleapis.com/v1beta',
      ),
      defaultOpenAiModel: const String.fromEnvironment(
        'OPENAI_MODEL',
        defaultValue: 'gpt-4o-mini',
      ),
      defaultGeminiModel: const String.fromEnvironment(
        'GEMINI_MODEL',
        defaultValue: 'gemini-2.0-flash',
      ),
      firebaseProjectId: const String.fromEnvironment('FIREBASE_PROJECT_ID'),
      firebaseApiKey: const String.fromEnvironment('FIREBASE_API_KEY'),
    );
  }

  final AppEnvironment environment;
  final String appName;
  final String assistantName;
  final Duration requestTimeout;
  final int maxRetries;
  final bool enableVerboseLogging;
  final String defaultGeminiApiKey;
  final String defaultOpenAiApiKey;
  final String openAiBaseUrl;
  final String geminiBaseUrl;
  final String defaultOpenAiModel;
  final String defaultGeminiModel;
  final String firebaseProjectId;
  final String firebaseApiKey;

  bool get isProduction => environment == AppEnvironment.prod;
  bool get isFirebaseSyncConfigured =>
      firebaseProjectId.trim().isNotEmpty && firebaseApiKey.trim().isNotEmpty;
}
