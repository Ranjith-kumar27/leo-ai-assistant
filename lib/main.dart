import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leo_ai_assistant/app.dart';
import 'package:leo_ai_assistant/core/config/app_config.dart';
import 'package:leo_ai_assistant/core/logging/app_logger.dart';
import 'package:leo_ai_assistant/core/storage/local_storage.dart';
import 'package:leo_ai_assistant/di/providers.dart';
import 'package:leo_ai_assistant/features/tasks/data/services/local_notification_reminder_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  final config = AppConfig.fromEnvironment();
  final logger = AppLogger(enabled: config.enableVerboseLogging);

  await runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      FlutterError.onError = (FlutterErrorDetails details) {
        logger.error(
          'FlutterError',
          details.exceptionAsString(),
          error: details.exception,
          stackTrace: details.stack,
        );
      };

      PlatformDispatcher.instance.onError =
          (Object error, StackTrace stackTrace) {
            logger.error(
              'PlatformDispatcherError',
              error.toString(),
              error: error,
              stackTrace: stackTrace,
            );
            return true;
          };

      final prefs = await SharedPreferences.getInstance();
      final localStorage = SharedPrefsLocalStorage(prefs);
      final reminderService = LocalNotificationReminderService(logger: logger);
      await reminderService.initialize();

      runApp(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(config),
            loggerProvider.overrideWithValue(logger),
            localStorageProvider.overrideWithValue(localStorage),
            taskReminderServiceProvider.overrideWithValue(reminderService),
          ],
          child: const LeoApp(),
        ),
      );
    },
    (Object error, StackTrace stackTrace) {
      logger.error(
        'UncaughtZoneError',
        error.toString(),
        error: error,
        stackTrace: stackTrace,
      );
    },
  );
}
