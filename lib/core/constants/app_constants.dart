/// Design tokens, storage keys, and behavioral limits shared across Leo.
abstract final class AppConstants {
  static const String assistantName = 'Leo';
  static const String appVersion = '1.1.0';

  // Persistent preference keys
  static const String keyOnboardingComplete = 'leo.onboarding.complete';
  static const String keySettings = 'leo.settings.v1';
  static const String keyConversations = 'leo.conversations.v1';
  static const String keyTasks = 'leo.tasks.v1';
  static const String keyNotes = 'leo.notes.v1';
  static const String keySyncMeta = 'leo.sync.meta.v1';

  // Secure storage keys (Keychain / Android Keystore)
  static const String secureKeyOpenAi = 'leo.secret.openai_api_key';
  static const String secureKeyGemini = 'leo.secret.gemini_api_key';
  static const String secureKeySyncPassphrase = 'leo.secret.sync_passphrase';
  static const String secureKeySyncRefreshToken =
      'leo.secret.sync_refresh_token';
  static const String secureKeyFirebaseApiKey = 'leo.secret.firebase_api_key';

  // Input & context limits
  static const int maxMessageLength = 4000;
  static const int maxContextMessages = 16;
  static const int maxConversationsStored = 50;
  static const int maxTaskTitleLength = 140;
  static const int maxNoteTitleLength = 120;

  // Spacing scale (8pt grid with 4pt half-step)
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 16;
  static const double spaceLg = 24;
  static const double spaceXl = 32;

  // Border radii
  static const double radiusSm = 10;
  static const double radiusMd = 16;
  static const double radiusLg = 22;
  static const double radiusPill = 999;

  // Standard animation durations
  static const Duration animFast = Duration(milliseconds: 160);
  static const Duration animNormal = Duration(milliseconds: 280);
  static const Duration animSlow = Duration(milliseconds: 420);

  // Prompt suggestions for empty chat state
  static const List<String> starterPrompts = <String>[
    'Add a task to review my sprint backlog tomorrow',
    'Plan a focused 2-hour deep work session',
    'Save a note about my app launch checklist',
    'Summarize my open tasks and priorities',
  ];

  // System prompt guiding live LLM providers (Gemini / OpenAI)
  static const String leoSystemPrompt = '''
You are Leo, an intelligent, calm, concise, and proactive AI personal assistant built for mobile.
Guidelines:
- Respond clearly and practically with scannable formatting when listing steps.
- Be warm and professional without unnecessary filler.
- If the user asks to create a task or save a note, acknowledge it clearly and provide actionable follow-up advice.
- Never fabricate real-time external data (live prices, weather, breaking news) when you do not have tool access; clearly state what is assumed or unavailable.
''';
}
