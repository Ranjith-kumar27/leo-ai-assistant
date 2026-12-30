import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leo_ai_assistant/app.dart';
import 'package:leo_ai_assistant/di/providers.dart';
import 'package:leo_ai_assistant/features/tasks/domain/services/task_reminder_service.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_local_storage.dart';
import 'helpers/fake_secret_store.dart';

void main() {
  testWidgets('completes onboarding, chats with Leo, and creates a task', (
    tester,
  ) async {
    final storage = FakeLocalStorage();
    final secretStore = FakeSecretStore();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localStorageProvider.overrideWithValue(storage),
          secretStoreProvider.overrideWithValue(secretStore),
          taskReminderServiceProvider.overrideWithValue(
            const NoOpTaskReminderService(),
          ),
        ],
        child: const LeoApp(),
      ),
    );
    await tester.pump();
    // Verify branded splash screen displays on cold start
    expect(find.text('Your Private AI Assistant'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    await tester.pumpAndSettle();

    // Verify onboarding opens on first launch after splash completes
    expect(find.text('Meet Leo'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Personalize Leo'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Ranjith');
    await tester.tap(find.text('Start chatting with Leo'));
    await tester.pumpAndSettle();

    // Lands in Leo Chat
    expect(find.text('Leo'), findsWidgets);
    expect(find.textContaining('Ranjith'), findsOneWidget);

    // Send a task-creation command
    await tester.enterText(
      find.byType(TextField),
      'Add a task to ship Leo v1 tomorrow',
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Task added: Ship Leo v1'), findsOneWidget);

    // Switch to Tasks tab and verify the task persisted
    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();

    expect(find.text('Ship Leo v1'), findsOneWidget);
  });
}
