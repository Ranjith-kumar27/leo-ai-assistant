import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leo_ai_assistant/core/utils/id_generator.dart';
import 'package:leo_ai_assistant/di/providers.dart';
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

void main() {
  ProviderContainer buildContainer({FakeLocalStorage? storage}) {
    return ProviderContainer(
      overrides: [
        localStorageProvider.overrideWithValue(storage ?? FakeLocalStorage()),
        secretStoreProvider.overrideWithValue(FakeSecretStore()),
        idGeneratorProvider.overrideWithValue(_SeqIds()),
        taskReminderServiceProvider.overrideWithValue(
          const NoOpTaskReminderService(),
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
  });
}
