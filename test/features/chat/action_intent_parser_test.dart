import 'package:flutter_test/flutter_test.dart';
import 'package:leo_ai_assistant/features/chat/data/services/action_intent_parser.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/assistant_action.dart';
import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 29, 10, 30);

  group('ActionIntentParser', () {
    test('parses task creation with high priority and tomorrow due date', () {
      final action = ActionIntentParser.parse(
        'Add a task to submit sprint report tomorrow urgent',
        now: fixedNow,
      );

      expect(action, isA<CreateTaskAction>());
      final task = action! as CreateTaskAction;
      expect(task.title, 'Submit sprint report');
      expect(task.priority, TaskPriority.high);
      expect(task.dueDate, DateTime(2026, 12, 30));
    });

    test('parses remind me command into task', () {
      final action = ActionIntentParser.parse(
        'Remind me to call dentist today',
        now: fixedNow,
      );

      expect(action, isA<CreateTaskAction>());
      final task = action! as CreateTaskAction;
      expect(task.title, 'Call dentist');
      expect(task.dueDate, DateTime(2026, 12, 29));
      expect(task.priority, TaskPriority.medium);
    });

    test('parses note with explicit colon title and body', () {
      final action = ActionIntentParser.parse(
        'Save a note about Launch checklist: verify iOS signing and Android icons',
        now: fixedNow,
      );

      expect(action, isA<CreateNoteAction>());
      final note = action! as CreateNoteAction;
      expect(note.title, 'Launch checklist');
      expect(note.content, 'verify iOS signing and Android icons');
      expect(note.tags, containsAll(<String>['leo', 'project']));
    });

    test('returns null for normal conversation prompt', () {
      final action = ActionIntentParser.parse(
        'What is the best way to structure a Flutter app?',
        now: fixedNow,
      );

      expect(action, isNull);
    });
  });
}
