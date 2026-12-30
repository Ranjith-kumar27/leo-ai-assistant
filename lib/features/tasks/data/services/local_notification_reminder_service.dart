import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:leo_ai_assistant/core/errors/failure.dart';
import 'package:leo_ai_assistant/core/logging/app_logger.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';
import 'package:leo_ai_assistant/features/tasks/domain/services/task_reminder_service.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// On-device scheduled notification service using `flutter_local_notifications`.
final class LocalNotificationReminderService implements TaskReminderService {
  LocalNotificationReminderService({
    required this._logger,
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String _channelId = 'leo_task_reminders';
  static const String _channelName = 'Leo Task Reminders';
  static const String _channelDescription =
      'Local reminders for tasks with upcoming due dates.';

  final AppLogger _logger;
  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  /// Computes a deterministic positive 31-bit notification ID from [taskId]
  /// using FNV-1a so IDs remain stable across restarts.
  static int notificationIdForTask(String taskId) {
    var hash = 0x811c9dc5;
    for (final unit in taskId.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash & 0x7FFFFFFF;
  }

  /// Resolves the notification fire time for [task]. Date-only midnight due
  /// dates default to 9:00 AM local time. Returns `null` when completed,
  /// missing a due date, or already in the past.
  static DateTime? resolveReminderTime(TaskItem task, {required DateTime now}) {
    if (task.isCompleted || task.dueDate == null) return null;
    final due = task.dueDate!;
    final isMidnight =
        due.hour == 0 &&
        due.minute == 0 &&
        due.second == 0 &&
        due.millisecond == 0;
    final target = isMidnight ? DateTime(due.year, due.month, due.day, 9) : due;
    return target.isAfter(now) ? target : null;
  }

  /// Converts a local wall-clock [localTime] into a [tz.TZDateTime] preserving
  /// local wall-clock fields inside [location] (defaults to `tz.local`).
  static tz.TZDateTime toLocalTzDateTime(
    DateTime localTime, {
    tz.Location? location,
  }) {
    final target = localTime.isUtc ? localTime.toLocal() : localTime;
    return tz.TZDateTime(
      location ?? tz.local,
      target.year,
      target.month,
      target.day,
      target.hour,
      target.minute,
      target.second,
      target.millisecond,
    );
  }

  /// Configures `tz.local` to match the device timezone offset (preferring an
  /// exact abbreviation/name match) so wall-clock reminders fire at the right
  /// local time instead of falling back to UTC.
  static void configureLocalTimeZone({DateTime? referenceNow}) {
    final now = referenceNow ?? DateTime.now();
    final targetOffset = now.timeZoneOffset;
    final targetName = now.timeZoneName;

    tz.Location? exactMatch;
    tz.Location? offsetMatch;

    for (final location in tz.timeZoneDatabase.locations.values) {
      final sample = tz.TZDateTime.from(now.toUtc(), location);
      if (sample.timeZoneOffset != targetOffset) continue;
      if (sample.timeZoneName == targetName) {
        exactMatch = location;
        break;
      }
      offsetMatch ??= location;
    }

    final resolved = exactMatch ?? offsetMatch;
    if (resolved != null) {
      tz.setLocalLocation(resolved);
    }
  }

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      configureLocalTimeZone();
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );
      await _plugin.initialize(settings: initSettings);
      _initialized = true;
    } catch (error, stackTrace) {
      _logger.error(
        'LocalNotificationReminderService',
        'Failed to initialize notifications',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<Result<bool>> requestPermission() async {
    await initialize();
    try {
      var granted = true;
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidImpl != null) {
        granted = await androidImpl.requestNotificationsPermission() ?? true;
      }
      final iosImpl = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (iosImpl != null) {
        granted =
            await iosImpl.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            granted;
      }
      return Success<bool>(granted);
    } catch (error, stackTrace) {
      _logger.error(
        'LocalNotificationReminderService',
        'Failed requesting notification permission',
        error: error,
        stackTrace: stackTrace,
      );
      return const Err<bool>(
        UnexpectedFailure(
          message: 'Could not request notification permissions.',
        ),
      );
    }
  }

  @override
  Future<void> scheduleTaskReminder(
    TaskItem task, {
    required DateTime now,
  }) async {
    await initialize();
    if (!_initialized) return;

    final id = notificationIdForTask(task.id);
    final reminderTime = resolveReminderTime(task, now: now);
    if (reminderTime == null) {
      await cancelTaskReminder(task.id);
      return;
    }

    try {
      final scheduledDate = toLocalTzDateTime(reminderTime);
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: 'Task reminder · ${task.priority.label}',
        body: task.title,
        payload: task.id,
      );
    } catch (error, stackTrace) {
      _logger.warning(
        'LocalNotificationReminderService',
        'Could not schedule reminder for task ${task.id}: $error',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> cancelTaskReminder(String taskId) async {
    await initialize();
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: notificationIdForTask(taskId));
    } catch (_) {}
  }

  @override
  Future<void> cancelAllReminders() async {
    await initialize();
    if (!_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }

  @override
  Future<void> syncTasks(List<TaskItem> tasks, {required DateTime now}) async {
    await initialize();
    if (!_initialized) return;
    await cancelAllReminders();
    for (final task in tasks) {
      await scheduleTaskReminder(task, now: now);
    }
  }
}
