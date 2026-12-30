import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leo_ai_assistant/core/errors/failure.dart';
import 'package:leo_ai_assistant/di/providers.dart';
import 'package:leo_ai_assistant/features/sync/data/services/sync_encryption_service.dart';
import 'package:leo_ai_assistant/features/sync/presentation/controllers/sync_controller.dart';
import 'package:leo_ai_assistant/features/tasks/domain/services/task_reminder_service.dart';

import '../../helpers/fake_local_storage.dart';
import '../../helpers/fake_secret_store.dart';

void main() {
  test('importEncryptedBackup fails and does not report success when persistence fails', () async {
    final storage = FakeLocalStorage();
    final secretStore = FakeSecretStore();
    final container = ProviderContainer(
      overrides: [
        localStorageProvider.overrideWithValue(storage),
        secretStoreProvider.overrideWithValue(secretStore),
        syncEncryptionServiceProvider.overrideWithValue(
          SyncEncryptionService(iterations: 1000),
        ),
        taskReminderServiceProvider.overrideWithValue(
          const NoOpTaskReminderService(),
        ),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 30, 3, 0)),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(syncControllerProvider.notifier);
    final passResult = await notifier.savePassphrase('strong-passphrase');
    expect(passResult.isSuccess, isTrue);

    final exported = await notifier.exportEncryptedBackup();
    expect(exported.isSuccess, isTrue);

    // Simulate storage write failure during restore.
    storage.throwOnWrite = true;
    final restoreResult = await notifier.importEncryptedBackup(
      exported.valueOrNull!,
    );

    expect(restoreResult.isFailure, isTrue);
    expect(restoreResult.failureOrNull, isA<StorageFailure>());
    expect(container.read(syncControllerProvider).lastSyncedAt, isNull);
    expect(
      container.read(syncControllerProvider).statusMessage,
      isNot('Backup restored successfully.'),
    );
  });
}
