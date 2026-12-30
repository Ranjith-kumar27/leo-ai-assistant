import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';

/// Contract for scheduling local due-date reminder notifications for tasks.
abstract interface class TaskReminderService {
  Future<void> initialize();

  Future<Result<bool>> requestPermission();

  Future<void> scheduleTaskReminder(TaskItem task, {required DateTime now});

  Future<void> cancelTaskReminder(String taskId);

  Future<void> cancelAllReminders();

  Future<void> syncTasks(List<TaskItem> tasks, {required DateTime now});
}

/// No-op implementation used in unit/widget tests without platform channels.
final class NoOpTaskReminderService implements TaskReminderService {
  const NoOpTaskReminderService();

  @override
  Future<void> initialize() async {}

  @override
  Future<Result<bool>> requestPermission() async => const Success<bool>(true);

  @override
  Future<void> scheduleTaskReminder(
    TaskItem task, {
    required DateTime now,
  }) async {}

  @override
  Future<void> cancelTaskReminder(String taskId) async {}

  @override
  Future<void> cancelAllReminders() async {}

  @override
  Future<void> syncTasks(List<TaskItem> tasks, {required DateTime now}) async {}
}
