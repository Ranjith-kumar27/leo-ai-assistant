// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'लियो';

  @override
  String get splashTagline => 'आपका निजी एआई सहायक';

  @override
  String get navLeo => 'लियो';

  @override
  String get navTasks => 'कार्य';

  @override
  String get navNotes => 'नोट्स';

  @override
  String get navSettings => 'सेटिंग्स';

  @override
  String get chatAskHint => 'लियो से कुछ भी पूछें...';

  @override
  String get chatSendTooltip => 'संदेश भेजें';

  @override
  String get chatHistoryTooltip => 'चैट इतिहास';

  @override
  String get chatNewTooltip => 'नई चैट';

  @override
  String get chatSubtitle =>
      'आज आपका ध्यान केंद्रित रखने में लियो कैसे मदद कर सकता है?';

  @override
  String get chatTryAsking => 'ये पूछकर देखें';

  @override
  String chatActiveEngine(String provider) {
    return 'सक्रिय इंजन: $provider';
  }

  @override
  String get settingsTitle => 'सेटिंग्स';

  @override
  String get settingsProfile => 'प्रोफ़ाइल';

  @override
  String get settingsNameLabel => 'लियो आपको क्या बुलाए';

  @override
  String get settingsSave => 'सहेजें';

  @override
  String get settingsNameUpdated => 'नाम अपडेट हुआ';

  @override
  String get settingsAiProvider => 'AI प्रदाता';

  @override
  String get settingsApiKeys => 'एन्क्रिप्टेड API कुंजियाँ';

  @override
  String get settingsAppearance => 'थीम';

  @override
  String get settingsLanguage => 'भाषा';

  @override
  String get settingsBehavior => 'सहायक व्यवहार';

  @override
  String get settingsAutoCreateTitle => 'स्वतः कार्य और नोट्स बनाएँ';

  @override
  String get settingsAutoCreateSubtitle =>
      'चैट कमांड से सीधे कार्य और नोट्स सहेजने दें।';

  @override
  String get settingsStreamingTitle => 'क्लाउड उत्तर स्ट्रीम करें';

  @override
  String get settingsStreamingSubtitle =>
      'Gemini और OpenAI उत्तर रीयल टाइम में दिखाएँ।';
}
