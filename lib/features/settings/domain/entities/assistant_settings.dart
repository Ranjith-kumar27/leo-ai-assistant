import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

/// Supported AI backends powering Leo.
enum AiProvider {
  leoLocal(
    id: 'leo_local',
    label: 'Leo Local',
    subtitle: 'Private offline engine — zero API key required',
  ),
  gemini(
    id: 'gemini',
    label: 'Google Gemini',
    subtitle: 'Cloud intelligence via Gemini API',
  ),
  openAi(
    id: 'openai',
    label: 'OpenAI',
    subtitle: 'Cloud intelligence via OpenAI Chat Completions API',
  );

  const AiProvider({
    required this.id,
    required this.label,
    required this.subtitle,
  });

  final String id;
  final String label;
  final String subtitle;

  bool get requiresApiKey => this != AiProvider.leoLocal;

  static AiProvider fromId(String? value) {
    return AiProvider.values.firstWhere(
      (provider) => provider.id == value,
      orElse: () => AiProvider.leoLocal,
    );
  }
}

/// Theme preference persisted per device.
enum ThemePreference {
  system(id: 'system', label: 'System', mode: ThemeMode.system),
  dark(id: 'dark', label: 'Dark', mode: ThemeMode.dark),
  light(id: 'light', label: 'Light', mode: ThemeMode.light);

  const ThemePreference({
    required this.id,
    required this.label,
    required this.mode,
  });

  final String id;
  final String label;
  final ThemeMode mode;

  static ThemePreference fromId(String? value) {
    return ThemePreference.values.firstWhere(
      (pref) => pref.id == value,
      orElse: () => ThemePreference.system,
    );
  }
}

/// User preferences for Leo.
final class AssistantSettings extends Equatable {
  const AssistantSettings({
    this.userName = 'Friend',
    this.provider = AiProvider.leoLocal,
    this.themePreference = ThemePreference.system,
    this.hasCompletedOnboarding = false,
    this.autoCreateActions = true,
    this.geminiModel = 'gemini-2.0-flash',
    this.openAiModel = 'gpt-4o-mini',
  });

  final String userName;
  final AiProvider provider;
  final ThemePreference themePreference;
  final bool hasCompletedOnboarding;
  final bool autoCreateActions;
  final String geminiModel;
  final String openAiModel;

  AssistantSettings copyWith({
    String? userName,
    AiProvider? provider,
    ThemePreference? themePreference,
    bool? hasCompletedOnboarding,
    bool? autoCreateActions,
    String? geminiModel,
    String? openAiModel,
  }) {
    return AssistantSettings(
      userName: userName ?? this.userName,
      provider: provider ?? this.provider,
      themePreference: themePreference ?? this.themePreference,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      autoCreateActions: autoCreateActions ?? this.autoCreateActions,
      geminiModel: geminiModel ?? this.geminiModel,
      openAiModel: openAiModel ?? this.openAiModel,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'userName': userName,
    'provider': provider.id,
    'themePreference': themePreference.id,
    'hasCompletedOnboarding': hasCompletedOnboarding,
    'autoCreateActions': autoCreateActions,
    'geminiModel': geminiModel,
    'openAiModel': openAiModel,
  };

  factory AssistantSettings.fromJson(Map<String, Object?> json) {
    final rawName = (json['userName'] as String?)?.trim();
    final rawGemini = (json['geminiModel'] as String?)?.trim();
    final rawOpenAi = (json['openAiModel'] as String?)?.trim();

    return AssistantSettings(
      userName: (rawName == null || rawName.isEmpty) ? 'Friend' : rawName,
      provider: AiProvider.fromId(json['provider'] as String?),
      themePreference: ThemePreference.fromId(
        json['themePreference'] as String?,
      ),
      hasCompletedOnboarding: json['hasCompletedOnboarding'] == true,
      autoCreateActions: json['autoCreateActions'] as bool? ?? true,
      geminiModel: (rawGemini == null || rawGemini.isEmpty)
          ? 'gemini-2.0-flash'
          : rawGemini,
      openAiModel: (rawOpenAi == null || rawOpenAi.isEmpty)
          ? 'gpt-4o-mini'
          : rawOpenAi,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    userName,
    provider,
    themePreference,
    hasCompletedOnboarding,
    autoCreateActions,
    geminiModel,
    openAiModel,
  ];
}
