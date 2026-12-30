import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/features/sync/domain/entities/sync_models.dart';

/// Auth session returned after signing in to a [CloudSyncBackend].
final class SyncAuthSession {
  const SyncAuthSession({required this.userId, required this.email});

  final String userId;
  final String email;
}

/// Abstract remote storage contract for Leo's encrypted sync envelope.
/// Keeps cloud storage decoupled so Firebase, Supabase, or custom servers
/// can be swapped without touching encryption or UI logic.
abstract interface class CloudSyncBackend {
  bool get isConfigured;

  bool get isSignedIn;

  String? get signedInEmail;

  Future<Result<SyncAuthSession>> signInWithEmail({
    required String email,
    required String password,
  });

  Future<Result<SyncAuthSession>> signUpWithEmail({
    required String email,
    required String password,
  });

  Future<void> signOut();

  Future<Result<void>> pushEnvelope(EncryptedEnvelope envelope);

  Future<Result<EncryptedEnvelope?>> pullEnvelope();

  Future<Result<void>> deleteRemoteEnvelope();
}
