// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Leo';

  @override
  String get splashTagline => 'Tu asistente de IA privado';

  @override
  String get navLeo => 'Leo';

  @override
  String get navTasks => 'Tareas';

  @override
  String get navNotes => 'Notas';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get chatAskHint => 'Pregúntale a Leo...';

  @override
  String get chatSendTooltip => 'Enviar mensaje';

  @override
  String get chatHistoryTooltip => 'Historial de conversaciones';

  @override
  String get chatNewTooltip => 'Nuevo chat';

  @override
  String get chatSubtitle =>
      '¿Cómo puede ayudarte Leo a mantener el enfoque hoy?';

  @override
  String get chatTryAsking => 'Prueba a preguntar';

  @override
  String chatActiveEngine(String provider) {
    return 'Motor activo: $provider';
  }

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsProfile => 'Perfil';

  @override
  String get settingsNameLabel => 'Cómo te llama Leo';

  @override
  String get settingsSave => 'Guardar';

  @override
  String get settingsNameUpdated => 'Nombre actualizado';

  @override
  String get settingsAiProvider => 'Proveedor de IA';

  @override
  String get settingsApiKeys => 'Claves API cifradas';

  @override
  String get settingsAppearance => 'Apariencia';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsBehavior => 'Comportamiento del asistente';

  @override
  String get settingsAutoCreateTitle => 'Crear tareas y notas automáticamente';

  @override
  String get settingsAutoCreateSubtitle =>
      'Permite que Leo guarde tareas y notas directamente desde el chat.';

  @override
  String get settingsStreamingTitle => 'Transmitir respuestas en la nube';

  @override
  String get settingsStreamingSubtitle =>
      'Muestra las respuestas de Gemini y OpenAI token por token en tiempo real.';
}
