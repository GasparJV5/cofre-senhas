import 'dart:convert';

/// Envelope criptografado versionado (PBKDF2-HMAC-SHA256 + AES-256-GCM).
class EncryptedEnvelope {
  const EncryptedEnvelope({
    required this.version,
    required this.iterations,
    required this.saltBase64,
    required this.nonceBase64,
    required this.ciphertextBase64,
    required this.macBase64,
  });

  static const String expectedFormat = 'cofre-senhas-vault';
  static const int currentVersion = 1;
  static const String expectedKdf = 'pbkdf2-hmac-sha256';
  static const String expectedCipher = 'aes-256-gcm';

  final int version;
  final int iterations;
  final String saltBase64;
  final String nonceBase64;
  final String ciphertextBase64;
  final String macBase64;

  Map<String, dynamic> toJson() {
    return {
      'format': expectedFormat,
      'version': version,
      'kdf': expectedKdf,
      'iterations': iterations,
      'cipher': expectedCipher,
      'salt': saltBase64,
      'nonce': nonceBase64,
      'ciphertext': ciphertextBase64,
      'mac': macBase64,
    };
  }

  String toJsonString({bool pretty = false}) {
    final encoder = pretty
        ? const JsonEncoder.withIndent('  ')
        : const JsonEncoder();
    return encoder.convert(toJson());
  }

  factory EncryptedEnvelope.fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Formato de cofre criptografado inválido.');
    }
    return EncryptedEnvelope.fromJson(decoded);
  }

  factory EncryptedEnvelope.fromJson(Map<String, dynamic> json) {
    if (json['format'] != expectedFormat) {
      throw const FormatException('Arquivo não corresponde a um cofre válido.');
    }
    final version = json['version'];
    final iterations = json['iterations'];
    final salt = json['salt'];
    final nonce = json['nonce'];
    final ciphertext = json['ciphertext'];
    final mac = json['mac'];

    if (version is! int ||
        version != currentVersion ||
        iterations is! int ||
        iterations < 10000 ||
        salt is! String ||
        nonce is! String ||
        ciphertext is! String ||
        mac is! String) {
      throw const FormatException('Metadados criptográficos do cofre inválidos.');
    }

    return EncryptedEnvelope(
      version: version,
      iterations: iterations,
      saltBase64: salt,
      nonceBase64: nonce,
      ciphertextBase64: ciphertext,
      macBase64: mac,
    );
  }
}
