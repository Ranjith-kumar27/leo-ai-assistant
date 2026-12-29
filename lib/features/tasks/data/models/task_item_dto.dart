import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';

/// JSON serialization adapter for [TaskItem].
abstract final class TaskItemDto {
  static Map<String, Object?> toJson(TaskItem item) => <String, Object?>{
    'id': item.id,
    'title': item.title,
    'notes': item.notes,
    'dueDate': item.dueDate?.toIso8601String(),
    'priority': item.priority.id,
    'isCompleted': item.isCompleted,
    'createdAt': item.createdAt.toIso8601String(),
    'completedAt': item.completedAt?.toIso8601String(),
    'createdByLeo': item.createdByLeo,
  };

  static TaskItem? fromJson(Map<String, Object?> json) {
    final id = json['id'] as String?;
    final title = (json['title'] as String?)?.trim();
    final createdAtRaw = json['createdAt'] as String?;
    if (id == null || id.isEmpty || title == null || title.isEmpty) {
      return null;
    }
    final createdAt = DateTime.tryParse(createdAtRaw ?? '') ?? DateTime.now();
    final dueRaw = json['dueDate'] as String?;
    final completedRaw = json['completedAt'] as String?;

    return TaskItem(
      id: id,
      title: title,
      notes: (json['notes'] as String?) ?? '',
      dueDate: dueRaw != null ? DateTime.tryParse(dueRaw) : null,
      priority: TaskPriority.fromId(json['priority'] as String?),
      isCompleted: json['isCompleted'] == true,
      createdAt: createdAt,
      completedAt: completedRaw != null
          ? DateTime.tryParse(completedRaw)
          : null,
      createdByLeo: json['createdByLeo'] == true,
    );
  }
}
