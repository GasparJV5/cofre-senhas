import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import '../models/encrypted_envelope.dart';

/// Exceção lançada quando a senha-mestra está incorreta ou o cofre foi adulterado.
class VaultAuthException implements Exception {
  const VaultAuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Sessão de chave derivada mantida apenas em memória enquanto o cofre está aberto.
class DerivedVaultKey {
  DerivedVaultKey({
    required this.keyBytes,
    required this.salt,
    required this.iterations,
  });

  final List<int> keyBytes;
  final List<int> salt;
  final int iterations;

  SecretKey get secretKey => SecretKey(keyBytes);

  /// Sobrescreve os bytes sensíveis da chave na memória ao trancar o cofre.
  void wipe() {
    keyBytes.fillRange(0, keyBytes.length, 0);
  }
}

/// Camada criptográfica do cofre: PBKDF2-HMAC-SHA256 + AES-256-GCM (AEAD).
class VaultCrypto {
  VaultCrypto({this.defaultIterations = 120000});

  static const int saltLength = 16;
  static const int nonceLength = 12;

  final int defaultIterations;
  final AesGcm _cipher = AesGcm.with256bits();
  final Random _random = Random.secure();

  List<int> _randomBytes(int length) {
    return List<int>.generate(length, (_) => _random.nextInt(256));
  }

  /// Deriva uma chave AES-256 a partir da senha-mestra e do salt.
  Future<DerivedVaultKey> deriveKey({
    required String masterPassword,
    List<int>? salt,
    int? iterations,
  }) async {
    final usedSalt = salt ?? _randomBytes(saltLength);
    final usedIterations = iterations ?? defaultIterations;

    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: usedIterations,
      bits: 256,
    );

    final secretKey = await pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(masterPassword)),
      nonce: usedSalt,
    );
    final extracted = await secretKey.extractBytes();

    return DerivedVaultKey(
      keyBytes: List<int>.from(extracted),
      salt: List<int>.from(usedSalt),
      iterations: usedIterations,
    );
  }

  /// Criptografa um payload JSON usando uma chave já derivada e um NOVO nonce aleatório.
  Future<EncryptedEnvelope> encryptWithDerivedKey({
    required String plaintextJson,
    required DerivedVaultKey derivedKey,
  }) async {
    final nonce = _randomBytes(nonceLength);
    final secretBox = await _cipher.encrypt(
      utf8.encode(plaintextJson),
      secretKey: derivedKey.secretKey,
      nonce: nonce,
    );

    return EncryptedEnvelope(
      version: EncryptedEnvelope.currentVersion,
      iterations: derivedKey.iterations,
      saltBase64: base64Encode(derivedKey.salt),
      nonceBase64: base64Encode(secretBox.nonce),
      ciphertextBase64: base64Encode(secretBox.cipherText),
      macBase64: base64Encode(secretBox.mac.bytes),
    );
  }

  /// Deriva uma chave nova (salt e nonce inéditos) e criptografa o payload.
  Future<({EncryptedEnvelope envelope, DerivedVaultKey derivedKey})>
      encryptWithPassword({
    required String plaintextJson,
    required String masterPassword,
  }) async {
    final derivedKey = await deriveKey(masterPassword: masterPassword);
    final envelope = await encryptWithDerivedKey(
      plaintextJson: plaintextJson,
      derivedKey: derivedKey,
    );
    return (envelope: envelope, derivedKey: derivedKey);
  }

  /// Descriptografa um envelope e autentica integridade via tag GCM.
  Future<({String plaintextJson, DerivedVaultKey derivedKey})> decryptEnvelope({
    required EncryptedEnvelope envelope,
    required String masterPassword,
  }) async {
    final salt = base64Decode(envelope.saltBase64);
    final nonce = base64Decode(envelope.nonceBase64);
    final cipherText = base64Decode(envelope.ciphertextBase64);
    final macBytes = base64Decode(envelope.macBase64);

    final derivedKey = await deriveKey(
      masterPassword: masterPassword,
      salt: salt,
      iterations: envelope.iterations,
    );

    final secretBox = SecretBox(
      cipherText,
      nonce: nonce,
      mac: Mac(macBytes),
    );

    try {
      final clearBytes = await _cipher.decrypt(
        secretBox,
        secretKey: derivedKey.secretKey,
      );
      return (
        plaintextJson: utf8.decode(clearBytes),
        derivedKey: derivedKey,
      );
    } on SecretBoxAuthenticationError {
      derivedKey.wipe();
      throw const VaultAuthException(
        'Senha-mestra incorreta ou arquivo criptografado adulterado.',
      );
    }
  }
}
