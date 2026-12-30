import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/errors/failure.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/di/providers.dart';
import 'package:leo_ai_assistant/features/settings/presentation/controllers/settings_controller.dart';
import 'package:leo_ai_assistant/features/tasks/data/services/local_notification_reminder_service.dart';
import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';

/// Filter chips shown on the Tasks screen.
enum TaskFilter {
  all('All'),
  active('Open'),
  completed('Done');

  const TaskFilter(this.label);
  final String label;
}

/// Immutable state snapshot for the Tasks feature.
final class TasksState extends Equatable {
  const TasksState({
    required this.items,
    this.filter = TaskFilter.active,
    this.reminderNotice,
  });

  final List<TaskItem> items;
  final TaskFilter filter;
  final String? reminderNotice;

  int get openCount => items.where((item) => !item.isCompleted).length;
  int get completedCount => items.where((item) => item.isCompleted).length;

  List<TaskItem> get filteredItems {
    final filtered = switch (filter) {
      TaskFilter.all => [...items],
      TaskFilter.active => items.where((item) => !item.isCompleted).toList(),
      TaskFilter.completed => items.where((item) => item.isCompleted).toList(),
    };
    filtered.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      final priorityCmp = b.priority.sortWeight.compareTo(
        a.priority.sortWeight,
      );
      if (priorityCmp != 0) return priorityCmp;
      if (a.dueDate != null && b.dueDate != null) {
        return a.dueDate!.compareTo(b.dueDate!);
      }
      if (a.dueDate != null) return -1;
      if (b.dueDate != null) return 1;
      return b.createdAt.compareTo(a.createdAt);
    });
    return filtered;
  }

  TasksState copyWith({
    List<TaskItem>? items,
    TaskFilter? filter,
    String? reminderNotice,
    bool clearReminderNotice = false,
  }) {
    return TasksState(
      items: items ?? this.items,
      filter: filter ?? this.filter,
      reminderNotice: clearReminderNotice
          ? null
          : (reminderNotice ?? this.reminderNotice),
    );
  }

  @override
  List<Object?> get props => <Object?>[items, filter, reminderNotice];
}

/// Manages task CRUD operations with local persistence and rollback on error.
final class TasksController extends Notifier<TasksState> {
  @override
  TasksState build() {
    final initial = ref.watch(taskRepositoryProvider).loadTasks();
    return TasksState(items: initial);
  }

  void setFilter(TaskFilter filter) {
    state = state.copyWith(filter: filter);
  }

  void clearReminderNotice() {
    state = state.copyWith(clearReminderNotice: true);
  }

  Future<Result<TaskItem>> addTask({
    required String title,
    String notes = '',
    DateTime? dueDate,
    TaskPriority priority = TaskPriority.medium,
    bool createdByLeo = false,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      return const Err<TaskItem>(
        ValidationFailure(message: 'Task title cannot be empty.'),
      );
    }
    if (trimmed.length > AppConstants.maxTaskTitleLength) {
      return const Err<TaskItem>(
        ValidationFailure(
          message:
              'Task title must be ${AppConstants.maxTaskTitleLength} characters or fewer.',
        ),
      );
    }

    final item = TaskItem(
      id: ref.read(idGeneratorProvider).nextId(),
      title: trimmed,
      notes: notes.trim(),
      dueDate: dueDate,
      priority: priority,
      createdAt: ref.read(clockProvider)(),
      createdByLeo: createdByLeo,
    );

    final nextList = <TaskItem>[item, ...state.items];
    final persistResult = await _persist(nextList);
    if (persistResult.isSuccess) {
      await _scheduleReminderIfEnabled(item);
    }
    return persistResult.map((_) => item);
  }

  Future<Result<void>> updateTask(TaskItem updated) async {
    final trimmed = updated.title.trim();
    if (trimmed.isEmpty) {
      return const Err<void>(
        ValidationFailure(message: 'Task title cannot be empty.'),
      );
    }
    final sanitized = updated.copyWith(
      title: trimmed,
      notes: updated.notes.trim(),
    );
    final nextList = state.items
        .map((item) => item.id == updated.id ? sanitized : item)
        .toList(growable: false);
    final result = await _persist(nextList);
    if (result.isSuccess) {
      await _scheduleReminderIfEnabled(sanitized);
    }
    return result;
  }

  Future<Result<void>> toggleComplete(String taskId) async {
    final now = ref.read(clockProvider)();
    TaskItem? changed;
    final nextList = state.items
        .map((item) {
          if (item.id != taskId) return item;
          final willComplete = !item.isCompleted;
          changed = item.copyWith(
            isCompleted: willComplete,
            completedAt: willComplete ? now : null,
            clearCompletedAt: !willComplete,
          );
          return changed!;
        })
        .toList(growable: false);
    final result = await _persist(nextList);
    if (result.isSuccess && changed != null) {
      await _scheduleReminderIfEnabled(changed!);
    }
    return result;
  }

  Future<Result<void>> deleteTask(String taskId) async {
    final nextList = state.items
        .where((item) => item.id != taskId)
        .toList(growable: false);
    final result = await _persist(nextList);
    if (result.isSuccess) {
      await ref.read(taskReminderServiceProvider).cancelTaskReminder(taskId);
    }
    return result;
  }

  Future<Result<void>> clearCompleted() async {
    final removedIds = state.items
        .where((item) => item.isCompleted)
        .map((item) => item.id)
        .toList(growable: false);
    final nextList = state.items
        .where((item) => !item.isCompleted)
        .toList(growable: false);
    final result = await _persist(nextList);
    if (result.isSuccess) {
      final reminders = ref.read(taskReminderServiceProvider);
      for (final id in removedIds) {
        await reminders.cancelTaskReminder(id);
      }
    }
    return result;
  }

  Future<void> _scheduleReminderIfEnabled(TaskItem task) async {
    final enabled = ref.read(settingsControllerProvider).taskRemindersEnabled;
    final reminders = ref.read(taskReminderServiceProvider);
    final now = ref.read(clockProvider)();
    if (!enabled) {
      await reminders.cancelTaskReminder(task.id);
      return;
    }

    // Only prompt for runtime notification permission when a future reminder
    // is actually going to be scheduled.
    final hasFutureReminder =
        LocalNotificationReminderService.resolveReminderTime(task, now: now) !=
        null;
    if (!hasFutureReminder) {
      await reminders.cancelTaskReminder(task.id);
      return;
    }

    final permissionResult = await reminders.requestPermission();
    final granted = permissionResult.valueOrNull ?? false;
    if (!granted) {
      await ref
          .read(settingsControllerProvider.notifier)
          .setTaskRemindersEnabled(false);
      await reminders.cancelAllReminders();
      state = state.copyWith(
        reminderNotice: permissionResult.failureOrNull?.message ?? 'Notification permission denied. Task reminders have been turned off.',
      );
      return;
    }

    await reminders.scheduleTaskReminder(task, now: now);
  }

  Future<Result<void>> _persist(List<TaskItem> nextItems) async {
    final previous = state;
    state = state.copyWith(items: nextItems);
    final result = await ref.read(taskRepositoryProvider).saveTasks(nextItems);
    if (result.isFailure) {
      state = previous;
    }
    return result;
  }
}

final tasksControllerProvider = NotifierProvider<TasksController, TasksState>(
  TasksController.new,
);
