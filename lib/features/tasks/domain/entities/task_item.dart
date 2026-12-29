import 'package:equatable/equatable.dart';

/// Priority levels for user tasks managed by Leo.
enum TaskPriority {
  low(id: 'low', label: 'Low', sortWeight: 1),
  medium(id: 'medium', label: 'Medium', sortWeight: 2),
  high(id: 'high', label: 'High', sortWeight: 3);

  const TaskPriority({
    required this.id,
    required this.label,
    required this.sortWeight,
  });

  final String id;
  final String label;
  final int sortWeight;

  static TaskPriority fromId(String? value) {
    return TaskPriority.values.firstWhere(
      (priority) => priority.id == value,
      orElse: () => TaskPriority.medium,
    );
  }
}

/// Immutable task domain entity.
final class TaskItem extends Equatable {
  const TaskItem({
    required this.id,
    required this.title,
    required this.createdAt,
    this.notes = '',
    this.dueDate,
    this.priority = TaskPriority.medium,
    this.isCompleted = false,
    this.completedAt,
    this.createdByLeo = false,
  });

  final String id;
  final String title;
  final String notes;
  final DateTime? dueDate;
  final TaskPriority priority;
  final bool isCompleted;
  final DateTime createdAt;
  final DateTime? completedAt;
  final bool createdByLeo;

  bool isOverdue({DateTime? now}) {
    if (isCompleted || dueDate == null) return false;
    final reference = now ?? DateTime.now();
    final endOfDueDay = DateTime(
      dueDate!.year,
      dueDate!.month,
      dueDate!.day,
      23,
      59,
      59,
    );
    return endOfDueDay.isBefore(reference);
  }

  TaskItem copyWith({
    String? title,
    String? notes,
    DateTime? dueDate,
    bool clearDueDate = false,
    TaskPriority? priority,
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return TaskItem(
      id: id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      createdAt: createdAt,
      createdByLeo: createdByLeo,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    title,
    notes,
    dueDate,
    priority,
    isCompleted,
    createdAt,
    completedAt,
    createdByLeo,
  ];
}
