import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:leo_ai_assistant/core/config/app_config.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/errors/failure.dart';
import 'package:leo_ai_assistant/core/logging/app_logger.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/core/security/secret_store.dart';
import 'package:leo_ai_assistant/features/sync/domain/entities/sync_models.dart';
import 'package:leo_ai_assistant/features/sync/domain/services/cloud_sync_backend.dart';

/// Serverless Firebase Auth + Cloud Firestore REST adapter requiring zero
/// custom backend server and zero native `google-services.json` build coupling.
///
/// Configure with `--dart-define=FIREBASE_PROJECT_ID=...` and
/// `--dart-define=FIREBASE_API_KEY=...`. Only the encrypted ciphertext envelope
/// is ever stored under `users/{uid}/leo_sync/snapshot`.
final class FirebaseRestSyncBackend implements CloudSyncBackend {
  FirebaseRestSyncBackend({
    required this._config,
    required this._secretStore,
    required this._logger,
    http.Client? httpClient,
    DateTime Function()? clock,
  }) : _httpClient = httpClient ?? http.Client(),
       _clock = clock ?? DateTime.now;

  static const Duration _expirySafetyBuffer = Duration(seconds: 60);

  final AppConfig _config;
  final SecretStore _secretStore;
  final AppLogger _logger;
  final http.Client _httpClient;
  final DateTime Function() _clock;

  String? _idToken;
  DateTime? _tokenExpiresAt;
  String? _userId;
  String? _email;

  @override
  bool get isConfigured => _config.isFirebaseSyncConfigured;

  @override
  bool get isSignedIn => _userId != null && _idToken != null;

  @override
  String? get signedInEmail => _email;

  Uri _authUri(String action) => Uri.parse(
    'https://identitytoolkit.googleapis.com/v1/accounts:$action?key=${Uri.encodeQueryComponent(_config.firebaseApiKey.trim())}',
  );

  Uri _documentUri(String uid) => Uri.parse(
    'https://firestore.googleapis.com/v1/projects/${_config.firebaseProjectId.trim()}/databases/(default)/documents/users/$uid/leo_sync/snapshot',
  );

  bool _hasFreshToken() {
    if (_idToken == null || _userId == null) return false;
    final expiresAt = _tokenExpiresAt;
    if (expiresAt == null) return false;
    return _clock().toUtc().isBefore(expiresAt.subtract(_expirySafetyBuffer));
  }

  void _recordExpiry(Object? rawExpiresIn) {
    final seconds = switch (rawExpiresIn) {
      int value when value > 0 => value,
      String text => int.tryParse(text) ?? 3600,
      _ => 3600,
    };
    _tokenExpiresAt = _clock().toUtc().add(
      Duration(seconds: seconds > 0 ? seconds : 3600),
    );
  }

  @override
  Future<Result<SyncAuthSession>> signInWithEmail({
    required String email,
    required String password,
  }) => _authenticate('signInWithPassword', email: email, password: password);

  @override
  Future<Result<SyncAuthSession>> signUpWithEmail({
    required String email,
    required String password,
  }) => _authenticate('signUp', email: email, password: password);

  Future<Result<SyncAuthSession>> _authenticate(
    String action, {
    required String email,
    required String password,
  }) async {
    if (!isConfigured) {
      return const Err<SyncAuthSession>(
        ValidationFailure(
          message: 'Firebase is not configured yet. Supply FIREBASE_PROJECT_ID and FIREBASE_API_KEY.',
        ),
      );
    }

    try {
      final response = await _httpClient
          .post(
            _authUri(action),
            headers: const <String, String>{'Content-Type': 'application/json'},
            body: jsonEncode(<String, Object?>{
              'email': email.trim(),
              'password': password,
              'returnSecureToken': true,
            }),
          )
          .timeout(_config.requestTimeout);

      final decoded = _decodeMap(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final msg = _extractFirebaseError(decoded) ?? 'Authentication failed.';
        return Err<SyncAuthSession>(AuthFailure(message: msg));
      }

      final idToken = decoded['idToken'] as String?;
      final refreshToken = decoded['refreshToken'] as String?;
      final uid = decoded['localId'] as String?;
      final resolvedEmail = (decoded['email'] as String?) ?? email.trim();

      if (idToken == null || uid == null) {
        return const Err<SyncAuthSession>(
          AuthFailure(message: 'Invalid auth response from Firebase.'),
        );
      }

      _idToken = idToken;
      _userId = uid;
      _email = resolvedEmail;
      _recordExpiry(decoded['expiresIn']);
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _secretStore.write(
          key: AppConstants.secureKeySyncRefreshToken,
          value: refreshToken,
        );
      }
      return Success<SyncAuthSession>(
        SyncAuthSession(userId: uid, email: resolvedEmail),
      );
    } catch (error, stackTrace) {
      _logger.error(
        'FirebaseRestSyncBackend',
        'Firebase auth failed',
        error: error,
        stackTrace: stackTrace,
      );
      return const Err<SyncAuthSession>(
        NetworkFailure(message: 'Could not reach Firebase Auth. Try again.'),
      );
    }
  }

  Future<bool> _ensureIdToken({bool forceRefresh = false}) async {
    if (!forceRefresh && _hasFreshToken()) return true;
    if (!isConfigured) return false;

    final refreshToken = await _secretStore.read(
      AppConstants.secureKeySyncRefreshToken,
    );
    if (refreshToken == null || refreshToken.isEmpty) {
      _idToken = null;
      _tokenExpiresAt = null;
      return false;
    }

    try {
      final uri = Uri.parse(
        'https://securetoken.googleapis.com/v1/token?key=${Uri.encodeQueryComponent(_config.firebaseApiKey.trim())}',
      );
      final response = await _httpClient
          .post(
            uri,
            headers: const <String, String>{
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body:
                'grant_type=refresh_token&refresh_token=${Uri.encodeQueryComponent(refreshToken)}',
          )
          .timeout(_config.requestTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        _idToken = null;
        _tokenExpiresAt = null;
        return false;
      }
      final decoded = _decodeMap(response.body);
      final newIdToken = decoded['id_token'] as String?;
      final newUid = decoded['user_id'] as String?;
      final newRefreshToken = decoded['refresh_token'] as String?;
      if (newIdToken == null || newUid == null) {
        _idToken = null;
        _tokenExpiresAt = null;
        return false;
      }
      _idToken = newIdToken;
      _userId = newUid;
      _recordExpiry(decoded['expires_in']);
      if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
        await _secretStore.write(
          key: AppConstants.secureKeySyncRefreshToken,
          value: newRefreshToken,
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Executes an authenticated Firestore REST call, refreshing the Firebase ID
  /// token proactively when expired and retrying once on HTTP 401.
  Future<http.Response?> _sendWithAuthRetry(
    Future<http.Response> Function(String uid, String idToken) send,
  ) async {
    if (!await _ensureIdToken()) return null;
    var response = await send(_userId!, _idToken!);
    if (response.statusCode == 401) {
      final refreshed = await _ensureIdToken(forceRefresh: true);
      if (!refreshed) return response;
      response = await send(_userId!, _idToken!);
    }
    return response;
  }

  @override
  Future<void> signOut() async {
    _idToken = null;
    _tokenExpiresAt = null;
    _userId = null;
    _email = null;
    await _secretStore.delete(AppConstants.secureKeySyncRefreshToken);
  }

  @override
  Future<Result<void>> pushEnvelope(EncryptedEnvelope envelope) async {
    if (!isConfigured) {
      return const Err<void>(
        ValidationFailure(message: 'Firebase cloud sync is not configured.'),
      );
    }

    try {
      final body = jsonEncode(<String, Object?>{
        'fields': <String, Object?>{
          'payload': <String, String>{'stringValue': envelope.toJsonString()},
          'updatedAt': <String, String>{
            'stringValue': envelope.updatedAt.toUtc().toIso8601String(),
          },
        },
      });
      final response = await _sendWithAuthRetry(
        (uid, idToken) => _httpClient
            .patch(
              _documentUri(uid),
              headers: <String, String>{
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $idToken',
              },
              body: body,
            )
            .timeout(_config.requestTimeout),
      );
      if (response == null) {
        return const Err<void>(
          AuthFailure(message: 'Sign in to Firebase before syncing.'),
        );
      }
      if (response.statusCode == 401) {
        return const Err<void>(
          AuthFailure(message: 'Session expired. Please sign in again.'),
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return Err<void>(
          NetworkFailure(
            message:
                'Cloud upload failed (HTTP ${response.statusCode}). Check Firestore rules.',
          ),
        );
      }
      return const Success<void>(null);
    } catch (error, stackTrace) {
      _logger.error(
        'FirebaseRestSyncBackend',
        'Failed uploading encrypted envelope',
        error: error,
        stackTrace: stackTrace,
      );
      return const Err<void>(
        NetworkFailure(message: 'Could not upload encrypted backup.'),
      );
    }
  }

  @override
  Future<Result<EncryptedEnvelope?>> pullEnvelope() async {
    if (!isConfigured) {
      return const Err<EncryptedEnvelope?>(
        ValidationFailure(message: 'Firebase cloud sync is not configured.'),
      );
    }

    try {
      final response = await _sendWithAuthRetry(
        (uid, idToken) => _httpClient
            .get(
              _documentUri(uid),
              headers: <String, String>{'Authorization': 'Bearer $idToken'},
            )
            .timeout(_config.requestTimeout),
      );
      if (response == null) {
        return const Err<EncryptedEnvelope?>(
          AuthFailure(message: 'Sign in to Firebase before syncing.'),
        );
      }
      if (response.statusCode == 401) {
        return const Err<EncryptedEnvelope?>(
          AuthFailure(message: 'Session expired. Please sign in again.'),
        );
      }
      if (response.statusCode == 404) {
        return const Success<EncryptedEnvelope?>(null);
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return Err<EncryptedEnvelope?>(
          NetworkFailure(
            message: 'Cloud download failed (HTTP ${response.statusCode}).',
          ),
        );
      }

      final decoded = _decodeMap(response.body);
      final fields = decoded['fields'];
      if (fields is! Map) return const Success<EncryptedEnvelope?>(null);
      final payloadField = fields['payload'];
      if (payloadField is! Map) return const Success<EncryptedEnvelope?>(null);
      final rawPayload = payloadField['stringValue'];
      if (rawPayload is! String || rawPayload.isEmpty) {
        return const Success<EncryptedEnvelope?>(null);
      }

      return Success<EncryptedEnvelope?>(
        EncryptedEnvelope.fromJsonString(rawPayload),
      );
    } catch (error, stackTrace) {
      _logger.error(
        'FirebaseRestSyncBackend',
        'Failed pulling encrypted envelope',
        error: error,
        stackTrace: stackTrace,
      );
      return const Err<EncryptedEnvelope?>(
        NetworkFailure(message: 'Could not download encrypted backup.'),
      );
    }
  }

  @override
  Future<Result<void>> deleteRemoteEnvelope() async {
    if (!isConfigured) {
      return const Err<void>(
        AuthFailure(message: 'Sign in to delete your cloud copy.'),
      );
    }
    try {
      final response = await _sendWithAuthRetry(
        (uid, idToken) => _httpClient
            .delete(
              _documentUri(uid),
              headers: <String, String>{'Authorization': 'Bearer $idToken'},
            )
            .timeout(_config.requestTimeout),
      );
      if (response == null) {
        return const Err<void>(
          AuthFailure(message: 'Sign in to delete your cloud copy.'),
        );
      }
      if (response.statusCode == 401) {
        return const Err<void>(
          AuthFailure(message: 'Session expired. Please sign in again.'),
        );
      }
      if (response.statusCode == 404 ||
          (response.statusCode >= 200 && response.statusCode < 300)) {
        return const Success<void>(null);
      }
      return Err<void>(
        NetworkFailure(
          message:
              'Could not delete remote copy (HTTP ${response.statusCode}).',
        ),
      );
    } catch (_) {
      return const Err<void>(
        NetworkFailure(message: 'Network error while deleting cloud copy.'),
      );
    }
  }

  Map<String, Object?> _decodeMap(String body) {
    if (body.isEmpty) return <String, Object?>{};
    try {
      final decoded = jsonDecode(body);
      return decoded is Map
          ? decoded.cast<String, Object?>()
          : <String, Object?>{};
    } catch (_) {
      return <String, Object?>{};
    }
  }

  String? _extractFirebaseError(Map<String, Object?> decoded) {
    final err = decoded['error'];
    if (err is Map && err['message'] is String) {
      return AppLogger.redact(err['message'] as String);
    }
    return null;
  }
}
