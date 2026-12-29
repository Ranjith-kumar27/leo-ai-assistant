import 'package:flutter_test/flutter_test.dart';
import 'package:leo_ai_assistant/features/chat/data/services/leo_local_ai_service.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/assistant_action.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/chat_message.dart';
import 'package:leo_ai_assistant/features/chat/domain/services/ai_assistant_service.dart';
import 'package:leo_ai_assistant/features/notes/domain/entities/note_item.dart';
import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';

void main() {
  const service = LeoLocalAiService();
  final fixedNow = DateTime(2026, 12, 29, 9, 15);

  AssistantContext buildContext({
    List<TaskItem> tasks = const <TaskItem>[],
    List<NoteItem> notes = const <NoteItem>[],
  }) {
    return AssistantContext(
      userName: 'Ranjith',
      history: const <ChatMessage>[],
      tasks: tasks,
      notes: notes,
      now: fixedNow,
    );
  }

  group('LeoLocalAiService', () {
    test('greets user by name with open task count', () async {
      final result = await service.generateReply(
        prompt: 'Hi Leo',
        context: buildContext(
          tasks: <TaskItem>[
            TaskItem(id: '1', title: 'Ship app', createdAt: fixedNow),
          ],
        ),
      );

      final reply = result.valueOrNull!;
      expect(reply.providerLabel, 'Leo Local');
      expect(reply.text, contains('Good morning, Ranjith'));
      expect(reply.text, contains('1 open task'));
    });

    test('emits CreateTaskAction for task prompt', () async {
      final result = await service.generateReply(
        prompt: 'Add a task to buy coffee tomorrow',
        context: buildContext(),
      );

      final reply = result.valueOrNull!;
      expect(reply.actions.length, 1);
      expect(reply.actions.first, isA<CreateTaskAction>());
    });

    test('evaluates arithmetic expressions safely', () async {
      final result = await service.generateReply(
        prompt: 'Calculate (12 + 8) * 3',
        context: buildContext(),
      );

      expect(result.valueOrNull!.text, contains('60'));
    });

    test('summarizes open tasks sorted by priority', () async {
      final result = await service.generateReply(
        prompt: 'Summarize my open tasks',
        context: buildContext(
          tasks: <TaskItem>[
            TaskItem(
              id: '1',
              title: 'Low item',
              priority: TaskPriority.low,
              createdAt: fixedNow,
            ),
            TaskItem(
              id: '2',
              title: 'Critical bug',
              priority: TaskPriority.high,
              createdAt: fixedNow,
            ),
          ],
        ),
      );

      final text = result.valueOrNull!.text;
      expect(text.indexOf('Critical bug'), lessThan(text.indexOf('Low item')));
    });

    test('builds structured deep work plan', () async {
      final result = await service.generateReply(
        prompt: 'Plan a focused 2-hour deep work session',
        context: buildContext(),
      );

      expect(result.valueOrNull!.text, contains('Deep Sprint 1'));
    });

    test('handles division by zero gracefully without crashing', () async {
      final result = await service.generateReply(
        prompt: 'Calculate 10 / 0',
        context: buildContext(),
      );

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull!.text, isNot(contains('Infinity')));
    });
  });
}
