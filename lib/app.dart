import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/router/app_router.dart';
import 'package:leo_ai_assistant/core/theme/app_theme.dart';
import 'package:leo_ai_assistant/features/settings/presentation/controllers/settings_controller.dart';
import 'package:leo_ai_assistant/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Root MaterialApp configured with GoRouter, localization, and reactive theme mode.
class LeoApp extends ConsumerWidget {
  const LeoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(
      settingsControllerProvider.select((s) => s.themePreference.mode),
    );
    final locale = ref.watch(
      settingsControllerProvider.select((s) => s.language.locale),
    );

    return MaterialApp.router(
      title: AppConstants.assistantName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
