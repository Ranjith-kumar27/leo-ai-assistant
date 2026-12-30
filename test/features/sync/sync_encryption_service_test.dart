import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:leo_ai_assistant/features/sync/data/services/sync_encryption_service.dart';
import 'package:leo_ai_assistant/features/sync/domain/entities/sync_models.dart';

void main() {
  group('SyncEncryptionService', () {
    // Lower iteration count in unit tests to keep suite fast while exercising
    // real PBKDF2-HMAC-SHA256 + AES-256-GCM cryptography.
    final service = SyncEncryptionService(iterations: 1000);
    final now = DateTime.utc(2026, 12, 30, 3, 0);

    test('encrypts and decrypts payload round-trip cleanly', () async {
      const secretText = '{"tasks":[{"title":"Ship Leo"}]}';
      final envelope = await service.encrypt(
        plaintext: secretText,
        passphrase: 'correct-horse-battery-staple',
        now: now,
      );

      expect(envelope.ciphertextB64, isNot(contains('Ship Leo')));
      final serialized = envelope.toJsonString();
      final decoded = EncryptedEnvelope.fromJsonString(serialized);
      final decrypted = await service.decrypt(
        envelope: decoded,
        passphrase: 'correct-horse-battery-staple',
      );
      expect(decrypted, secretText);
    });

    test('rejects wrong passphrase', () async {
      final envelope = await service.encrypt(
        plaintext: 'private-note',
        passphrase: 'right-passphrase',
        now: now,
      );

      expect(
        () => service.decrypt(envelope: envelope, passphrase: 'wrong-password'),
        throwsA(isA<Object>()),
      );
    });

    test('rejects tampered ciphertext', () async {
      final envelope = await service.encrypt(
        plaintext: 'private-note',
        passphrase: 'right-passphrase',
        now: now,
      );

      final bytes = base64Decode(envelope.ciphertextB64);
      bytes[0] ^= 0xFF;
      final tampered = EncryptedEnvelope(
        version: envelope.version,
        kdfIterations: envelope.kdfIterations,
        saltB64: envelope.saltB64,
        nonceB64: envelope.nonceB64,
        ciphertextB64: base64Encode(bytes),
        macB64: envelope.macB64,
        updatedAt: envelope.updatedAt,
      );

      expect(
        () =>
            service.decrypt(envelope: tampered, passphrase: 'right-passphrase'),
        throwsA(isA<Object>()),
      );
    });

    test('rejects short passphrases', () async {
      expect(
        () => service.encrypt(plaintext: 'abc', passphrase: '123', now: now),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
