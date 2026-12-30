import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:leo_ai_assistant/core/config/app_config.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/logging/app_logger.dart';
import 'package:leo_ai_assistant/features/sync/data/services/firebase_rest_sync_backend.dart';
import 'package:leo_ai_assistant/features/sync/domain/entities/sync_models.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_secret_store.dart';

class _MockHttpClient extends Mock implements http.Client {}

void main() {
  late _MockHttpClient httpClient;
  late FakeSecretStore secretStore;
  late DateTime currentTime;

  const config = AppConfig(
    environment: AppEnvironment.dev,
    appName: 'Leo',
    assistantName: 'Leo',
    requestTimeout: Duration(seconds: 5),
    maxRetries: 0,
    enableVerboseLogging: false,
    firebaseProjectId: 'leo-test-project',
    firebaseApiKey: 'test-firebase-key',
  );

  final sampleEnvelope = EncryptedEnvelope(
    version: 1,
    kdfIterations: 1000,
    saltB64: 'c2FsdA==',
    nonceB64: 'bm9uY2U=',
    ciphertextB64: 'Y2lwaGVy',
    macB64: 'bWFj',
    updatedAt: DateTime.utc(2026, 12, 30, 3, 0),
  );

  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.com'));
  });

  setUp(() {
    httpClient = _MockHttpClient();
    secretStore = FakeSecretStore();
    currentTime = DateTime.utc(2026, 12, 30, 3, 0);
  });

  FirebaseRestSyncBackend buildBackend() => FirebaseRestSyncBackend(
    config: config,
    secretStore: secretStore,
    logger: AppLogger(enabled: false),
    httpClient: httpClient,
    clock: () => currentTime,
  );

  group('FirebaseRestSyncBackend token refresh', () {
    test(
      'proactively refreshes expired ID token before Firestore call',
      () async {
        final backend = buildBackend();

        when(
          () => httpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((invocation) async {
          final uri = invocation.positionalArguments.first as Uri;
          if (uri.host == 'identitytoolkit.googleapis.com') {
            return http.Response(
              jsonEncode({
                'idToken': 'token-1',
                'refreshToken': 'refresh-1',
                'localId': 'uid-1',
                'email': 'leo@example.com',
                'expiresIn': '3600',
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'id_token': 'token-2',
              'refresh_token': 'refresh-2',
              'user_id': 'uid-1',
              'expires_in': '3600',
            }),
            200,
          );
        });

        final authHeaders = <String>[];
        when(
          () => httpClient.patch(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((invocation) async {
          final headers =
              invocation.namedArguments[#headers] as Map<String, String>;
          authHeaders.add(headers['Authorization'] ?? '');
          return http.Response('{}', 200);
        });

        final signIn = await backend.signInWithEmail(
          email: 'leo@example.com',
          password: 'password123',
        );
        expect(signIn.isSuccess, isTrue);

        // Advance clock past the 1-hour expiry window.
        currentTime = currentTime.add(const Duration(minutes: 61));

        final pushResult = await backend.pushEnvelope(sampleEnvelope);
        expect(pushResult.isSuccess, isTrue);
        expect(authHeaders, <String>['Bearer token-2']);
        expect(
          await secretStore.read(AppConstants.secureKeySyncRefreshToken),
          'refresh-2',
        );
      },
    );

    test('refreshes token and retries once on HTTP 401', () async {
      final backend = buildBackend();

      when(
        () => httpClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((invocation) async {
        final uri = invocation.positionalArguments.first as Uri;
        if (uri.host == 'identitytoolkit.googleapis.com') {
          return http.Response(
            jsonEncode({
              'idToken': 'token-stale',
              'refreshToken': 'refresh-1',
              'localId': 'uid-1',
              'email': 'leo@example.com',
              'expiresIn': '3600',
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'id_token': 'token-fresh',
            'user_id': 'uid-1',
            'expires_in': '3600',
          }),
          200,
        );
      });

      var getCalls = 0;
      when(() => httpClient.get(any(), headers: any(named: 'headers')))
          .thenAnswer((invocation) async {
            getCalls++;
            final headers =
                invocation.namedArguments[#headers] as Map<String, String>;
            if (getCalls == 1) {
              expect(headers['Authorization'], 'Bearer token-stale');
              return http.Response('{}', 401);
            }
            expect(headers['Authorization'], 'Bearer token-fresh');
            return http.Response(
              jsonEncode({
                'fields': {
                  'payload': {'stringValue': sampleEnvelope.toJsonString()},
                },
              }),
              200,
            );
          });

      await backend.signInWithEmail(
        email: 'leo@example.com',
        password: 'password123',
      );

      final pull = await backend.pullEnvelope();
      expect(pull.isSuccess, isTrue);
      expect(pull.valueOrNull, sampleEnvelope);
      expect(getCalls, 2);
    });
  });
}
