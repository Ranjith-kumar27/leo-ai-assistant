import 'package:leo_ai_assistant/features/chat/domain/entities/assistant_action.dart';
import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';

/// Parses explicit task and note creation commands from natural language.
abstract final class ActionIntentParser {
  static final RegExp _taskPattern = RegExp(
    r'^(?:please\s+)?(?:add|create|new|schedule|set)\s+(?:a\s+)?(?:task|todo|to-do|reminder)(?:\s+(?:to|for|called|named))?\s*[:\-]?\s+(.+)$',
    caseSensitive: false,
  );

  static final RegExp _remindMePattern = RegExp(
    r'^(?:please\s+)?remind\s+me\s+(?:to\s+)?(.+)$',
    caseSensitive: false,
  );

  static final RegExp _notePattern = RegExp(
    r'^(?:please\s+)?(?:save|create|add|take|write|make)\s+(?:a\s+)?note(?:\s+(?:about|for|titled|called|that))?\s*[:\-]?\s+(.+)$',
    caseSensitive: false,
  );

  static final RegExp _noteThatPattern = RegExp(
    r'^(?:please\s+)?note\s+that\s+(.+)$',
    caseSensitive: false,
  );

  /// Extracts a [CreateTaskAction] or [CreateNoteAction] if explicitly requested.
  static AssistantAction? parse(String prompt, {required DateTime now}) {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty) return null;

    final taskMatch =
        _taskPattern.firstMatch(trimmed) ??
        _remindMePattern.firstMatch(trimmed);
    if (taskMatch != null) {
      final rawBody = taskMatch.group(1)?.trim() ?? '';
      if (rawBody.length >= 2) {
        return _buildTaskAction(rawBody, now: now);
      }
    }

    final noteMatch =
        _notePattern.firstMatch(trimmed) ??
        _noteThatPattern.firstMatch(trimmed);
    if (noteMatch != null) {
      final rawBody = noteMatch.group(1)?.trim() ?? '';
      if (rawBody.length >= 2) {
        return _buildNoteAction(rawBody);
      }
    }

    return null;
  }

  static CreateTaskAction _buildTaskAction(
    String rawBody, {
    required DateTime now,
  }) {
    final lower = rawBody.toLowerCase();
    var priority = TaskPriority.medium;
    if (lower.contains('urgent') ||
        lower.contains('asap') ||
        lower.contains('high priority') ||
        lower.contains('important')) {
      priority = TaskPriority.high;
    } else if (lower.contains('low priority') || lower.contains('whenever')) {
      priority = TaskPriority.low;
    }

    DateTime? dueDate;
    final today = DateTime(now.year, now.month, now.day);
    if (lower.contains('tomorrow')) {
      dueDate = today.add(const Duration(days: 1));
    } else if (lower.contains('today') || lower.contains('tonight')) {
      dueDate = today;
    } else if (lower.contains('next week')) {
      dueDate = today.add(const Duration(days: 7));
    }

    var cleaned = rawBody
        .replaceAll(
          RegExp(
            r'\b(?:high priority|low priority|urgent|asap)\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'\b(?:today|tomorrow|tonight|next week)\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();

    cleaned = cleaned.replaceAll(RegExp(r'[,.\-;:\s]+$'), '').trim();
    if (cleaned.isEmpty) {
      cleaned = rawBody;
    }
    cleaned = _capitalize(cleaned);

    return CreateTaskAction(
      title: cleaned,
      priority: priority,
      dueDate: dueDate,
    );
  }

  static CreateNoteAction _buildNoteAction(String rawBody) {
    final separatorIndex = rawBody.indexOf(':');
    String title;
    String content;

    if (separatorIndex > 1 && separatorIndex < 60) {
      title = _capitalize(rawBody.substring(0, separatorIndex).trim());
      content = rawBody.substring(separatorIndex + 1).trim();
    } else {
      final words = rawBody.split(RegExp(r'\s+'));
      final titleWords = words.take(6).join(' ');
      title = _capitalize(
        titleWords.replaceAll(RegExp(r'[,.\-;:\s]+$'), '').trim(),
      );
      content = _capitalize(rawBody);
    }

    if (content.isEmpty) {
      content = title;
    }

    final tags = <String>['leo'];
    final lower = rawBody.toLowerCase();
    if (lower.contains('meeting') || lower.contains('standup')) {
      tags.add('meeting');
    } else if (lower.contains('launch') || lower.contains('project')) {
      tags.add('project');
    } else if (lower.contains('idea')) {
      tags.add('idea');
    }

    return CreateNoteAction(title: title, content: content, tags: tags);
  }

  static String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}
