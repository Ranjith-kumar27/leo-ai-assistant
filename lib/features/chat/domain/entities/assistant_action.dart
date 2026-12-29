import 'package:equatable/equatable.dart';
import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';

/// Structured side-effect action executed by Leo during a chat turn.
sealed class AssistantAction extends Equatable {
  const AssistantAction();
}

final class CreateTaskAction extends AssistantAction {
  const CreateTaskAction({
    required this.title,
    this.priority = TaskPriority.medium,
    this.dueDate,
    this.notes = '',
  });

  final String title;
  final TaskPriority priority;
  final DateTime? dueDate;
  final String notes;

  @override
  List<Object?> get props => <Object?>[title, priority, dueDate, notes];
}

final class CreateNoteAction extends AssistantAction {
  const CreateNoteAction({
    required this.title,
    required this.content,
    this.tags = const <String>[],
  });

  final String title;
  final String content;
  final List<String> tags;

  @override
  List<Object?> get props => <Object?>[title, content, tags];
}

/// Persisted badge describing a tool action that Leo performed on a message.
final class ExecutedActionBadge extends Equatable {
  const ExecutedActionBadge({
    required this.type,
    required this.label,
    this.targetId,
  });

  final String type; // 'task_created' | 'note_created'
  final String label;
  final String? targetId;

  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'label': label,
    'targetId': targetId,
  };

  static ExecutedActionBadge? fromJson(Map<String, Object?> json) {
    final type = json['type'] as String?;
    final label = json['label'] as String?;
    if (type == null || label == null || label.isEmpty) return null;
    return ExecutedActionBadge(
      type: type,
      label: label,
      targetId: json['targetId'] as String?,
    );
  }

  @override
  List<Object?> get props => <Object?>[type, label, targetId];
}
