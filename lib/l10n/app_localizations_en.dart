// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Leo';

  @override
  String get splashTagline => 'Your Private AI Assistant';

  @override
  String get navLeo => 'Leo';

  @override
  String get navTasks => 'Tasks';

  @override
  String get navNotes => 'Notes';

  @override
  String get navSettings => 'Settings';

  @override
  String get chatAskHint => 'Ask Leo anything...';

  @override
  String get chatSendTooltip => 'Send message';

  @override
  String get chatHistoryTooltip => 'Conversation history';

  @override
  String get chatNewTooltip => 'New chat';

  @override
  String get chatSubtitle => 'How can Leo help you stay focused today?';

  @override
  String get chatTryAsking => 'Try asking';

  @override
  String chatActiveEngine(String provider) {
    return 'Active engine: $provider';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsProfile => 'Profile';

  @override
  String get settingsNameLabel => 'How Leo addresses you';

  @override
  String get settingsSave => 'Save';

  @override
  String get settingsNameUpdated => 'Name updated';

  @override
  String get settingsAiProvider => 'AI Provider';

  @override
  String get settingsApiKeys => 'Encrypted API Keys';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsBehavior => 'Assistant Behavior';

  @override
  String get settingsAutoCreateTitle => 'Auto-create tasks & notes';

  @override
  String get settingsAutoCreateSubtitle =>
      'Let Leo save tasks and notes directly from chat commands.';

  @override
  String get settingsStreamingTitle => 'Stream cloud responses';

  @override
  String get settingsStreamingSubtitle =>
      'Show Gemini and OpenAI replies token by token in real time.';
}
