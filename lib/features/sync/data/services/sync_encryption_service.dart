import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:leo_ai_assistant/features/sync/domain/entities/sync_models.dart';

/// Client-side zero-knowledge encryption using PBKDF2-HMAC-SHA256 key
/// derivation and authenticated AES-256-GCM encryption.
final class SyncEncryptionService {
  SyncEncryptionService({this.iterations = 100000});

  final int iterations;
  final AesGcm _aesGcm = AesGcm.with256bits();
  final Random _random = Random.secure();

  List<int> _randomBytes(int length) =>
      List<int>.generate(length, (_) => _random.nextInt(256));

  Future<SecretKey> _deriveKey({
    required String passphrase,
    required List<int> salt,
    required int kdfIterations,
  }) {
    final kdf = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: kdfIterations,
      bits: 256,
    );
    return kdf.deriveKeyFromPassword(password: passphrase, nonce: salt);
  }

  /// Encrypts [plaintext] under [passphrase] with a fresh random salt & nonce.
  Future<EncryptedEnvelope> encrypt({
    required String plaintext,
    required String passphrase,
    required DateTime now,
  }) async {
    if (passphrase.trim().length < 6) {
      throw const FormatException(
        'Sync passphrase must be at least 6 characters long.',
      );
    }

    final salt = _randomBytes(16);
    final nonce = _randomBytes(12);
    final key = await _deriveKey(
      passphrase: passphrase,
      salt: salt,
      kdfIterations: iterations,
    );
    final secretBox = await _aesGcm.encrypt(
      utf8.encode(plaintext),
      secretKey: key,
      nonce: nonce,
    );

    return EncryptedEnvelope(
      version: EncryptedEnvelope.currentVersion,
      kdfIterations: iterations,
      saltB64: base64Encode(salt),
      nonceB64: base64Encode(secretBox.nonce),
      ciphertextB64: base64Encode(secretBox.cipherText),
      macB64: base64Encode(secretBox.mac.bytes),
      updatedAt: now.toUtc(),
    );
  }

  /// Decrypts and authenticates [envelope] using [passphrase]. Throws on wrong
  /// passphrase or tampered ciphertext.
  Future<String> decrypt({
    required EncryptedEnvelope envelope,
    required String passphrase,
  }) async {
    final salt = base64Decode(envelope.saltB64);
    final nonce = base64Decode(envelope.nonceB64);
    final ciphertext = base64Decode(envelope.ciphertextB64);
    final macBytes = base64Decode(envelope.macB64);

    final key = await _deriveKey(
      passphrase: passphrase,
      salt: salt,
      kdfIterations: envelope.kdfIterations,
    );
    final secretBox = SecretBox(ciphertext, nonce: nonce, mac: Mac(macBytes));
    final clearBytes = await _aesGcm.decrypt(secretBox, secretKey: key);
    return utf8.decode(clearBytes);
  }
}
