import 'package:flutter_test/flutter_test.dart';
import 'package:leo_ai_assistant/features/tasks/data/services/local_notification_reminder_service.dart';
import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  final now = DateTime(2026, 12, 30, 8, 0);

  TaskItem buildTask({
    String id = 'task-1',
    DateTime? dueDate,
    bool isCompleted = false,
  }) => TaskItem(
    id: id,
    title: 'Submit sprint report',
    dueDate: dueDate,
    isCompleted: isCompleted,
    createdAt: now,
  );

  group('LocalNotificationReminderService helpers', () {
    test('produces deterministic positive 31-bit notification IDs', () {
      final id1 = LocalNotificationReminderService.notificationIdForTask('abc');
      final id2 = LocalNotificationReminderService.notificationIdForTask('abc');
      final id3 = LocalNotificationReminderService.notificationIdForTask('xyz');

      expect(id1, id2);
      expect(id1, isNonNegative);
      expect(id1, lessThanOrEqualTo(0x7FFFFFFF));
      expect(id1, isNot(id3));
    });

    test('defaults date-only midnight due dates to 9:00 AM', () {
      final task = buildTask(dueDate: DateTime(2026, 12, 31));
      final scheduled = LocalNotificationReminderService.resolveReminderTime(
        task,
        now: now,
      );
      expect(scheduled, DateTime(2026, 12, 31, 9));
    });

    test('preserves explicit future due time', () {
      final due = DateTime(2026, 12, 30, 14, 30);
      final task = buildTask(dueDate: due);
      expect(
        LocalNotificationReminderService.resolveReminderTime(task, now: now),
        due,
      );
    });

    test('skips completed, missing due date, and past tasks', () {
      expect(
        LocalNotificationReminderService.resolveReminderTime(
          buildTask(),
          now: now,
        ),
        isNull,
      );
      expect(
        LocalNotificationReminderService.resolveReminderTime(
          buildTask(dueDate: DateTime(2026, 12, 31), isCompleted: true),
          now: now,
        ),
        isNull,
      );
      expect(
        LocalNotificationReminderService.resolveReminderTime(
          buildTask(dueDate: DateTime(2026, 12, 29, 10)),
          now: now,
        ),
        isNull,
      );
    });

    test('preserves local wall-clock fields inside target tz.Location', () {
      tz_data.initializeTimeZones();
      final kolkata = tz.getLocation('Asia/Kolkata');
      final localDue = DateTime(2026, 12, 31, 9, 0);

      final scheduled = LocalNotificationReminderService.toLocalTzDateTime(
        localDue,
        location: kolkata,
      );

      expect(scheduled.location, kolkata);
      expect(scheduled.year, 2026);
      expect(scheduled.month, 12);
      expect(scheduled.day, 31);
      expect(scheduled.hour, 9);
      expect(scheduled.minute, 0);
      expect(scheduled.toUtc().hour, 3);
      expect(scheduled.toUtc().minute, 30);
    });
  });
}
