import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/core/utils/id_generator.dart';
import 'package:leo_ai_assistant/di/providers.dart';
import 'package:leo_ai_assistant/features/settings/presentation/controllers/settings_controller.dart';
import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';
import 'package:leo_ai_assistant/features/tasks/domain/services/task_reminder_service.dart';
import 'package:leo_ai_assistant/features/tasks/presentation/controllers/tasks_controller.dart';

import '../../helpers/fake_local_storage.dart';
import '../../helpers/fake_secret_store.dart';

class _SeqIds implements IdGenerator {
  int _n = 0;

  @override
  String nextId() => 'task-${++_n}';
}

class _FakeReminderService implements TaskReminderService {
  _FakeReminderService({required this.permissionGranted});

  bool permissionGranted;
  int requestPermissionCalls = 0;
  int scheduleCalls = 0;
  int cancelAllCalls = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<Result<bool>> requestPermission() async {
    requestPermissionCalls++;
    return Success<bool>(permissionGranted);
  }

  @override
  Future<void> scheduleTaskReminder(
    TaskItem task, {
    required DateTime now,
  }) async {
    scheduleCalls++;
  }

  @override
  Future<void> cancelTaskReminder(String taskId) async {}

  @override
  Future<void> cancelAllReminders() async {
    cancelAllCalls++;
  }

  @override
  Future<void> syncTasks(List<TaskItem> tasks, {required DateTime now}) async {}
}

void main() {
  ProviderContainer buildContainer({
    FakeLocalStorage? storage,
    TaskReminderService? reminders,
  }) {
    return ProviderContainer(
      overrides: [
        localStorageProvider.overrideWithValue(storage ?? FakeLocalStorage()),
        secretStoreProvider.overrideWithValue(FakeSecretStore()),
        idGeneratorProvider.overrideWithValue(_SeqIds()),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 30, 8, 0)),
        taskReminderServiceProvider.overrideWithValue(
          reminders ?? const NoOpTaskReminderService(),
        ),
      ],
    );
  }

  group('TasksController', () {
    test('rejects empty task titles', () async {
      final container = buildContainer();
      addTearDown(container.dispose);

      final result = await container
          .read(tasksControllerProvider.notifier)
          .addTask(title: '   ');

      expect(result.isFailure, isTrue);
      expect(container.read(tasksControllerProvider).items, isEmpty);
    });

    test(
      'sorts open tasks by priority and supports toggling completion',
      () async {
        final container = buildContainer();
        addTearDown(container.dispose);

        final notifier = container.read(tasksControllerProvider.notifier);
        await notifier.addTask(title: 'Low', priority: TaskPriority.low);
        final high = await notifier.addTask(
          title: 'High',
          priority: TaskPriority.high,
        );

        final ordered = container.read(tasksControllerProvider).filteredItems;
        expect(ordered.first.title, 'High');

        await notifier.toggleComplete(high.valueOrNull!.id);
        expect(container.read(tasksControllerProvider).openCount, 1);
        expect(container.read(tasksControllerProvider).completedCount, 1);
      },
    );

    test('rolls back state when storage write fails', () async {
      final storage = FakeLocalStorage();
      final container = buildContainer(storage: storage);
      addTearDown(container.dispose);

      storage.throwOnWrite = true;
      final result = await container
          .read(tasksControllerProvider.notifier)
          .addTask(title: 'Should rollback');

      expect(result.isFailure, isTrue);
      expect(container.read(tasksControllerProvider).items, isEmpty);
    });

    test('requests permission before scheduling and disables reminders when denied', () async {
      final reminders = _FakeReminderService(permissionGranted: false);
      final container = buildContainer(reminders: reminders);
      addTearDown(container.dispose);

      await container
          .read(tasksControllerProvider.notifier)
          .addTask(title: 'Pay bill', dueDate: DateTime(2026, 12, 31, 10));

      expect(reminders.requestPermissionCalls, 1);
      expect(reminders.scheduleCalls, 0);
      expect(reminders.cancelAllCalls, 1);
      expect(
        container.read(settingsControllerProvider).taskRemindersEnabled,
        isFalse,
      );
      expect(
        container.read(tasksControllerProvider).reminderNotice,
        contains('Notification permission denied'),
      );
    });
  });
}
