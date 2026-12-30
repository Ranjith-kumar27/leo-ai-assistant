import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leo_ai_assistant/core/errors/failure.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/core/utils/id_generator.dart';
import 'package:leo_ai_assistant/di/providers.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/chat_message.dart';
import 'package:leo_ai_assistant/features/chat/domain/services/ai_assistant_service.dart';
import 'package:leo_ai_assistant/features/chat/presentation/controllers/chat_controller.dart';
import 'package:leo_ai_assistant/features/notes/presentation/controllers/notes_controller.dart';
import 'package:leo_ai_assistant/features/tasks/domain/services/task_reminder_service.dart';
import 'package:leo_ai_assistant/features/tasks/presentation/controllers/tasks_controller.dart';

import '../../helpers/fake_local_storage.dart';
import '../../helpers/fake_secret_store.dart';

class _SequenceIdGenerator implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() => 'id-${++_counter}';
}

class _DelayedAiService implements AiAssistantService {
  final Completer<Result<AssistantReply>> completer =
      Completer<Result<AssistantReply>>();

  @override
  Future<Result<AssistantReply>> generateReply({
    required String prompt,
    required AssistantContext context,
  }) => completer.future;
}

class _FailingAiService implements AiAssistantService {
  @override
  Future<Result<AssistantReply>> generateReply({
    required String prompt,
    required AssistantContext context,
  }) async {
    return const Err<AssistantReply>(
      NetworkFailure(message: 'Offline failure'),
    );
  }
}

class _StreamingAiService implements StreamingAiAssistantService {
  @override
  Future<Result<AssistantReply>> generateReply({
    required String prompt,
    required AssistantContext context,
  }) async {
    return const Success<AssistantReply>(
      AssistantReply(text: 'Hello stream!', providerLabel: 'TestStream'),
    );
  }

  @override
  Stream<Result<AssistantStreamEvent>> streamReply({
    required String prompt,
    required AssistantContext context,
  }) async* {
    yield const Success<AssistantStreamEvent>(AssistantStreamDelta('Hello '));
    yield const Success<AssistantStreamEvent>(AssistantStreamDelta('stream!'));
    yield const Success<AssistantStreamEvent>(
      AssistantStreamCompleted(
        AssistantReply(text: 'Hello stream!', providerLabel: 'TestStream'),
      ),
    );
  }
}

void main() {
  ProviderContainer buildContainer({
    FakeLocalStorage? storage,
    AiAssistantService? customService,
  }) {
    final localStorage = storage ?? FakeLocalStorage();
    return ProviderContainer(
      overrides: [
        localStorageProvider.overrideWithValue(localStorage),
        secretStoreProvider.overrideWithValue(FakeSecretStore()),
        idGeneratorProvider.overrideWithValue(_SequenceIdGenerator()),
        taskReminderServiceProvider.overrideWithValue(
          const NoOpTaskReminderService(),
        ),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 29, 12, 0)),
        if (customService != null)
          aiServiceResolverProvider.overrideWithValue((_) => customService),
      ],
    );
  }

  group('ChatController', () {
    test('creates task from chat prompt and attaches action badge', () async {
      final container = buildContainer();
      addTearDown(container.dispose);

      await container
          .read(chatControllerProvider.notifier)
          .sendMessage('Add a task to prepare release notes tomorrow urgent');

      final chatState = container.read(chatControllerProvider);
      final tasksState = container.read(tasksControllerProvider);

      expect(chatState.isGenerating, isFalse);
      expect(chatState.activeMessages.length, 2);
      expect(chatState.activeMessages.last.actionBadges.length, 1);
      expect(tasksState.items.length, 1);
      expect(tasksState.items.first.title, 'Prepare release notes');
      expect(tasksState.items.first.createdByLeo, isTrue);
    });

    test('creates note from chat prompt', () async {
      final container = buildContainer();
      addTearDown(container.dispose);

      await container
          .read(chatControllerProvider.notifier)
          .sendMessage('Save a note about Demo: show Android and iOS builds');

      final notes = container.read(notesControllerProvider).items;
      expect(notes.length, 1);
      expect(notes.first.title, 'Demo');
      expect(notes.first.createdByLeo, isTrue);
    });

    test('surfaces error bubble cleanly when provider fails', () async {
      final container = buildContainer(customService: _FailingAiService());
      addTearDown(container.dispose);

      await container
          .read(chatControllerProvider.notifier)
          .sendMessage('Hello');

      final messages = container.read(chatControllerProvider).activeMessages;
      expect(messages.length, 2);
      expect(messages.last.status, MessageStatus.error);
      expect(messages.last.content, 'Offline failure');
    });

    test(
      'ignores stale reply if user starts a new conversation mid-flight',
      () async {
        final delayed = _DelayedAiService();
        final container = buildContainer(customService: delayed);
        addTearDown(container.dispose);

        final future = container
            .read(chatControllerProvider.notifier)
            .sendMessage('Wait for reply');

        await Future<void>.delayed(Duration.zero);
        expect(container.read(chatControllerProvider).isGenerating, isTrue);

        container.read(chatControllerProvider.notifier).startNewConversation();
        expect(
          container.read(chatControllerProvider).activeConversation,
          isNull,
        );

        delayed.completer.complete(
          const Success<AssistantReply>(
            AssistantReply(text: 'Stale reply', providerLabel: 'Test'),
          ),
        );
        await future;

        expect(container.read(chatControllerProvider).activeMessages, isEmpty);
        expect(container.read(chatControllerProvider).isGenerating, isFalse);
      },
    );

    test('streams chunks progressively and finalizes reply', () async {
      final container = buildContainer(customService: _StreamingAiService());
      addTearDown(container.dispose);

      await container
          .read(chatControllerProvider.notifier)
          .sendMessage('Stream test');

      final chatState = container.read(chatControllerProvider);
      expect(chatState.isGenerating, isFalse);
      expect(chatState.activeMessages.length, 2);
      expect(chatState.activeMessages.last.content, 'Hello stream!');
      expect(chatState.activeMessages.last.status, MessageStatus.sent);
      expect(chatState.activeMessages.last.providerLabel, 'TestStream');
    });
  });
}
