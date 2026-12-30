import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/errors/failure.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/di/providers.dart';
import 'package:leo_ai_assistant/features/chat/presentation/controllers/chat_controller.dart';
import 'package:leo_ai_assistant/features/notes/presentation/controllers/notes_controller.dart';
import 'package:leo_ai_assistant/features/settings/presentation/controllers/settings_controller.dart';
import 'package:leo_ai_assistant/features/sync/domain/entities/sync_models.dart';
import 'package:leo_ai_assistant/features/tasks/presentation/controllers/tasks_controller.dart';

/// Immutable status snapshot for opt-in encrypted sync & portable backups.
final class SyncState extends Equatable {
  const SyncState({
    this.isBusy = false,
    this.hasPassphrase = false,
    this.firebaseConfigured = false,
    this.signedInEmail,
    this.lastSyncedAt,
    this.statusMessage,
  });

  final bool isBusy;
  final bool hasPassphrase;
  final bool firebaseConfigured;
  final String? signedInEmail;
  final DateTime? lastSyncedAt;
  final String? statusMessage;

  bool get isSignedIn => signedInEmail != null && signedInEmail!.isNotEmpty;

  SyncState copyWith({
    bool? isBusy,
    bool? hasPassphrase,
    bool? firebaseConfigured,
    String? signedInEmail,
    bool clearEmail = false,
    DateTime? lastSyncedAt,
    String? statusMessage,
    bool clearStatus = false,
  }) {
    return SyncState(
      isBusy: isBusy ?? this.isBusy,
      hasPassphrase: hasPassphrase ?? this.hasPassphrase,
      firebaseConfigured: firebaseConfigured ?? this.firebaseConfigured,
      signedInEmail: clearEmail ? null : (signedInEmail ?? this.signedInEmail),
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    isBusy,
    hasPassphrase,
    firebaseConfigured,
    signedInEmail,
    lastSyncedAt,
    statusMessage,
  ];
}

/// Manages zero-knowledge encrypted backups and opt-in Firebase cloud sync.
final class SyncController extends Notifier<SyncState> {
  @override
  SyncState build() {
    final backend = ref.watch(cloudSyncBackendProvider);
    final storedMeta = ref
        .read(localStorageProvider)
        .getJsonMap(AppConstants.keySyncMeta);
    final meta = storedMeta != null ? SyncMetadata.fromJson(storedMeta) : null;
    Future<void>.microtask(_loadPassphraseStatus);
    return SyncState(
      firebaseConfigured: backend.isConfigured,
      signedInEmail: meta?.signedInEmail,
      lastSyncedAt: meta?.lastSyncedAt,
    );
  }

  Future<void> _loadPassphraseStatus() async {
    final secret = await ref
        .read(secretStoreProvider)
        .read(AppConstants.secureKeySyncPassphrase);
    state = state.copyWith(hasPassphrase: (secret ?? '').isNotEmpty);
  }

  Future<Result<void>> savePassphrase(String passphrase) async {
    final trimmed = passphrase.trim();
    if (trimmed.length < 6) {
      return const Err<void>(
        ValidationFailure(
          message: 'Passphrase must be at least 6 characters long.',
        ),
      );
    }
    await ref
        .read(secretStoreProvider)
        .write(key: AppConstants.secureKeySyncPassphrase, value: trimmed);
    state = state.copyWith(
      hasPassphrase: true,
      statusMessage: 'Encryption passphrase saved securely on this device.',
    );
    return const Success<void>(null);
  }

  Future<Result<String>> exportEncryptedBackup() async {
    final passphrase = await ref
        .read(secretStoreProvider)
        .read(AppConstants.secureKeySyncPassphrase);
    if (passphrase == null || passphrase.isEmpty) {
      return const Err<String>(
        ValidationFailure(message: 'Set an encryption passphrase first.'),
      );
    }

    state = state.copyWith(isBusy: true, clearStatus: true);
    try {
      final now = ref.read(clockProvider)();
      final snapshot = _buildLocalSnapshot(now);
      final envelope = await ref
          .read(syncEncryptionServiceProvider)
          .encrypt(
            plaintext: snapshot.toJsonString(),
            passphrase: passphrase,
            now: now,
          );
      state = state.copyWith(
        isBusy: false,
        statusMessage: 'Encrypted backup generated.',
      );
      return Success<String>(envelope.toJsonString());
    } catch (error) {
      state = state.copyWith(isBusy: false);
      return Err<String>(
        UnexpectedFailure(message: 'Could not encrypt backup: $error'),
      );
    }
  }

  Future<Result<void>> importEncryptedBackup(String rawEnvelopeJson) async {
    final passphrase = await ref
        .read(secretStoreProvider)
        .read(AppConstants.secureKeySyncPassphrase);
    if (passphrase == null || passphrase.isEmpty) {
      return const Err<void>(
        ValidationFailure(message: 'Set your encryption passphrase first.'),
      );
    }

    state = state.copyWith(isBusy: true, clearStatus: true);
    try {
      final envelope = EncryptedEnvelope.fromJsonString(rawEnvelopeJson.trim());
      final plaintext = await ref
          .read(syncEncryptionServiceProvider)
          .decrypt(envelope: envelope, passphrase: passphrase);
      final snapshot = SyncSnapshot.fromJsonString(plaintext);
      final applyResult = await _applySnapshot(snapshot);
      if (applyResult.isFailure) {
        final failure = applyResult.failureOrNull!;
        state = state.copyWith(isBusy: false, statusMessage: failure.message);
        return Err<void>(failure);
      }
      await _saveMetadata(lastSyncedAt: snapshot.exportedAt);
      state = state.copyWith(
        isBusy: false,
        lastSyncedAt: snapshot.exportedAt,
        statusMessage: 'Backup restored successfully.',
      );
      return const Success<void>(null);
    } catch (_) {
      state = state.copyWith(isBusy: false);
      return const Err<void>(
        ValidationFailure(
          message: 'Could not decrypt backup. Check your passphrase and backup text.',
        ),
      );
    }
  }

  Future<Result<void>> signIn({
    required String email,
    required String password,
    bool createAccount = false,
  }) async {
    state = state.copyWith(isBusy: true, clearStatus: true);
    final backend = ref.read(cloudSyncBackendProvider);
    final result = createAccount
        ? await backend.signUpWithEmail(email: email, password: password)
        : await backend.signInWithEmail(email: email, password: password);
    return result.fold<Future<Result<void>>>(
      onSuccess: (session) async {
        await _saveMetadata(signedInEmail: session.email);
        state = state.copyWith(
          isBusy: false,
          signedInEmail: session.email,
          statusMessage: 'Signed in as ${session.email}.',
        );
        return const Success<void>(null);
      },
      onFailure: (failure) async {
        state = state.copyWith(isBusy: false, statusMessage: failure.message);
        return Err<void>(failure);
      },
    );
  }

  Future<void> signOut() async {
    await ref.read(cloudSyncBackendProvider).signOut();
    await _saveMetadata(clearEmail: true);
    state = state.copyWith(clearEmail: true, statusMessage: 'Signed out.');
  }

  /// Pushes the locally encrypted snapshot to Firebase. If [pullFirst] is true
  /// and the remote copy is newer, restores the remote copy locally instead.
  Future<Result<void>> syncNow({bool pullFirst = false}) async {
    final passphrase = await ref
        .read(secretStoreProvider)
        .read(AppConstants.secureKeySyncPassphrase);
    if (passphrase == null || passphrase.isEmpty) {
      return const Err<void>(
        ValidationFailure(message: 'Set an encryption passphrase first.'),
      );
    }

    final backend = ref.read(cloudSyncBackendProvider);
    state = state.copyWith(isBusy: true, clearStatus: true);
    try {
      if (pullFirst) {
        final pullResult = await backend.pullEnvelope();
        if (pullResult.isFailure) {
          state = state.copyWith(
            isBusy: false,
            statusMessage: pullResult.failureOrNull!.message,
          );
          return Err<void>(pullResult.failureOrNull!);
        }
        final remote = pullResult.valueOrNull;
        if (remote != null &&
            (state.lastSyncedAt == null ||
                remote.updatedAt.isAfter(state.lastSyncedAt!))) {
          final plaintext = await ref
              .read(syncEncryptionServiceProvider)
              .decrypt(envelope: remote, passphrase: passphrase);
          final snapshot = SyncSnapshot.fromJsonString(plaintext);
          final applyResult = await _applySnapshot(snapshot);
          if (applyResult.isFailure) {
            final failure = applyResult.failureOrNull!;
            state = state.copyWith(
              isBusy: false,
              statusMessage: failure.message,
            );
            return Err<void>(failure);
          }
          await _saveMetadata(lastSyncedAt: remote.updatedAt);
          state = state.copyWith(
            isBusy: false,
            lastSyncedAt: remote.updatedAt,
            statusMessage: 'Pulled latest encrypted snapshot from cloud.',
          );
          return const Success<void>(null);
        }
      }

      final now = ref.read(clockProvider)();
      final snapshot = _buildLocalSnapshot(now);
      final envelope = await ref
          .read(syncEncryptionServiceProvider)
          .encrypt(
            plaintext: snapshot.toJsonString(),
            passphrase: passphrase,
            now: now,
          );
      final pushResult = await backend.pushEnvelope(envelope);
      return await pushResult.fold<Future<Result<void>>>(
        onSuccess: (_) async {
          await _saveMetadata(lastSyncedAt: now);
          state = state.copyWith(
            isBusy: false,
            lastSyncedAt: now,
            statusMessage: 'Synced encrypted snapshot to cloud.',
          );
          return const Success<void>(null);
        },
        onFailure: (failure) async {
          state = state.copyWith(isBusy: false, statusMessage: failure.message);
          return Err<void>(failure);
        },
      );
    } catch (_) {
      state = state.copyWith(isBusy: false);
      return const Err<void>(
        ValidationFailure(
          message: 'Cloud sync failed. Verify your passphrase and connection.',
        ),
      );
    }
  }

  Future<Result<void>> deleteCloudCopy() async {
    state = state.copyWith(isBusy: true, clearStatus: true);
    final result = await ref
        .read(cloudSyncBackendProvider)
        .deleteRemoteEnvelope();
    state = state.copyWith(
      isBusy: false,
      statusMessage: result.isSuccess
          ? 'Encrypted cloud copy deleted.'
          : result.failureOrNull!.message,
    );
    return result;
  }

  SyncSnapshot _buildLocalSnapshot(DateTime now) {
    return SyncSnapshot(
      tasks: ref.read(tasksControllerProvider).items,
      notes: ref.read(notesControllerProvider).items,
      conversations: ref.read(chatControllerProvider).conversations,
      settings: ref.read(settingsControllerProvider),
      exportedAt: now,
    );
  }

  /// Persists every repository slice and returns the first failure without
  /// invalidating live controllers if any write fails.
  Future<Result<void>> _applySnapshot(SyncSnapshot snapshot) async {
    final tasksResult = await ref
        .read(taskRepositoryProvider)
        .saveTasks(snapshot.tasks);
    if (tasksResult.isFailure) return tasksResult;

    final notesResult = await ref
        .read(noteRepositoryProvider)
        .saveNotes(snapshot.notes);
    if (notesResult.isFailure) return notesResult;

    final chatsResult = await ref
        .read(chatRepositoryProvider)
        .saveConversations(snapshot.conversations);
    if (chatsResult.isFailure) return chatsResult;

    final settingsResult = await ref
        .read(settingsRepositoryProvider)
        .saveSettings(snapshot.settings.copyWith(hasCompletedOnboarding: true));
    if (settingsResult.isFailure) return settingsResult;

    ref
      ..invalidate(tasksControllerProvider)
      ..invalidate(notesControllerProvider)
      ..invalidate(chatControllerProvider)
      ..invalidate(settingsControllerProvider);
    return const Success<void>(null);
  }

  Future<void> _saveMetadata({
    String? signedInEmail,
    bool clearEmail = false,
    DateTime? lastSyncedAt,
  }) async {
    final nextEmail = clearEmail
        ? null
        : (signedInEmail ?? state.signedInEmail);
    final meta = SyncMetadata(
      signedInEmail: nextEmail,
      lastSyncedAt: lastSyncedAt ?? state.lastSyncedAt,
    );
    await ref
        .read(localStorageProvider)
        .setJsonMap(AppConstants.keySyncMeta, meta.toJson());
  }
}

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);
