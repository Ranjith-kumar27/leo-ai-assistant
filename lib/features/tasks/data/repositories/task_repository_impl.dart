import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/errors/app_exception.dart';
import 'package:leo_ai_assistant/core/errors/failure.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/core/storage/local_storage.dart';
import 'package:leo_ai_assistant/features/tasks/data/models/task_item_dto.dart';
import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';
import 'package:leo_ai_assistant/features/tasks/domain/repositories/task_repository.dart';

/// Local persistence implementation of [TaskRepository].
final class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl({required this._localStorage});

  final LocalStorage _localStorage;

  @override
  List<TaskItem> loadTasks() {
    final raw = _localStorage.getJsonList(AppConstants.keyTasks);
    return raw
        .map(TaskItemDto.fromJson)
        .whereType<TaskItem>()
        .toList(growable: false);
  }

  @override
  Future<Result<void>> saveTasks(List<TaskItem> tasks) async {
    try {
      final encoded = tasks.map(TaskItemDto.toJson).toList(growable: false);
      await _localStorage.setJsonList(AppConstants.keyTasks, encoded);
      return const Success<void>(null);
    } on StorageException catch (error) {
      return Err<void>(StorageFailure(message: error.message));
    } catch (_) {
      return const Err<void>(
        UnexpectedFailure(message: 'Could not save tasks.'),
      );
    }
  }
}
