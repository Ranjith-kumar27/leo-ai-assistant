import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';
import 'package:leo_ai_assistant/features/tasks/presentation/controllers/tasks_controller.dart';
import 'package:leo_ai_assistant/features/tasks/presentation/widgets/task_editor_sheet.dart';
import 'package:leo_ai_assistant/features/tasks/presentation/widgets/task_tile.dart';
import 'package:material_ui/material_ui.dart';

/// Full task management screen synced with Leo's conversational task actions.
class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref, {
    TaskItem? existingTask,
  }) async {
    final draft = await showModalBottomSheet<TaskDraft>(
      context: context,
      isScrollControlled: true,
      builder: (_) => TaskEditorSheet(existingTask: existingTask),
    );
    if (draft == null) return;

    final notifier = ref.read(tasksControllerProvider.notifier);
    final result = existingTask == null
        ? await notifier.addTask(
            title: draft.title,
            notes: draft.notes,
            priority: draft.priority,
            dueDate: draft.dueDate,
          )
        : await notifier.updateTask(
            existingTask.copyWith(
              title: draft.title,
              notes: draft.notes,
              priority: draft.priority,
              dueDate: draft.dueDate,
              clearDueDate: draft.dueDate == null,
            ),
          );

    if (!context.mounted) return;
    result.fold(
      onSuccess: (_) {},
      onFailure: (failure) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure.message)));
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tasksControllerProvider);
    final notifier = ref.read(tasksControllerProvider.notifier);
    final visibleTasks = state.filteredItems;
    final theme = Theme.of(context);

    ref.listen<String?>(
      tasksControllerProvider.select((s) => s.reminderNotice),
      (previous, next) {
        if (next != null && next != previous) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(next)));
          notifier.clearReminderNotice();
        }
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
        actions: <Widget>[
          if (state.completedCount > 0)
            TextButton(
              onPressed: () async {
                final result = await notifier.clearCompleted();
                if (!context.mounted) return;
                result.fold(
                  onSuccess: (_) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Cleared completed tasks')),
                    );
                  },
                  onFailure: (failure) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(failure.message)));
                  },
                );
              },
              child: const Text('Clear done'),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add task'),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spaceMd,
              AppConstants.spaceXs,
              AppConstants.spaceMd,
              AppConstants.spaceSm,
            ),
            child: Row(
              children: <Widget>[
                for (final filter in TaskFilter.values) ...<Widget>[
                  ChoiceChip(
                    label: Text(switch (filter) {
                      TaskFilter.all =>
                        '${filter.label} (${state.items.length})',
                      TaskFilter.active =>
                        '${filter.label} (${state.openCount})',
                      TaskFilter.completed =>
                        '${filter.label} (${state.completedCount})',
                    }),
                    selected: state.filter == filter,
                    onSelected: (_) => notifier.setFilter(filter),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: visibleTasks.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppConstants.spaceLg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.task_alt_rounded,
                            size: 52,
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.55,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            state.filter == TaskFilter.completed
                                ? 'No completed tasks yet'
                                : 'All clear for now',
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tap "Add task" or ask Leo in chat to create one for you.',
                            style: theme.textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spaceMd,
                      AppConstants.spaceSm,
                      AppConstants.spaceMd,
                      96,
                    ),
                    itemCount: visibleTasks.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final task = visibleTasks[index];
                      return TaskTile(
                        task: task,
                        onToggleComplete: () =>
                            notifier.toggleComplete(task.id),
                        onTap: () =>
                            _openEditor(context, ref, existingTask: task),
                        onDelete: () => notifier.deleteTask(task.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
