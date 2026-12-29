import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';

/// Repository contract for managing local tasks.
abstract interface class TaskRepository {
  List<TaskItem> loadTasks();
  Future<Result<void>> saveTasks(List<TaskItem> tasks);
}
