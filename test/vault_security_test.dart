import 'dart:convert';

import 'package:cofre_senhas/models/credential_entry.dart';
import 'package:cofre_senhas/models/encrypted_envelope.dart';
import 'package:cofre_senhas/security/password_generator.dart';
import 'package:cofre_senhas/security/vault_crypto.dart';
import 'package:cofre_senhas/services/vault_controller.dart';
import 'package:cofre_senhas/services/vault_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VaultCrypto (AES-256-GCM + PBKDF2)', () {
    final crypto = VaultCrypto(defaultIterations: 12000);

    test('criptografa e descriptografa corretamente com salt e nonce únicos', () async {
      const payload = '{"entries":[{"title":"Email","password":"segredo!"}]}';
      final first = await crypto.encryptWithPassword(
        plaintextJson: payload,
        masterPassword: 'SenhaMestraForte#2026',
      );
      final second = await crypto.encryptWithPassword(
        plaintextJson: payload,
        masterPassword: 'SenhaMestraForte#2026',
      );

      expect(first.envelope.saltBase64, isNot(second.envelope.saltBase64));
      expect(first.envelope.nonceBase64, isNot(second.envelope.nonceBase64));
      expect(first.envelope.ciphertextBase64, isNot(contains('segredo!')));

      final decrypted = await crypto.decryptEnvelope(
        envelope: first.envelope,
        masterPassword: 'SenhaMestraForte#2026',
      );
      expect(decrypted.plaintextJson, payload);

      first.derivedKey.wipe();
      second.derivedKey.wipe();
      decrypted.derivedKey.wipe();
      expect(decrypted.derivedKey.keyBytes.every((b) => b == 0), isTrue);
    });

    test('rejeita senha incorreta e rejeita ciphertext adulterado', () async {
      final enc = await crypto.encryptWithPassword(
        plaintextJson: '{"entries":[]}',
        masterPassword: 'SenhaCorreta@2026',
      );
      enc.derivedKey.wipe();

      await expectLater(
        crypto.decryptEnvelope(
          envelope: enc.envelope,
          masterPassword: 'SenhaErrada@2026',
        ),
        throwsA(isA<VaultAuthException>()),
      );

      final rawBytes = base64Decode(enc.envelope.ciphertextBase64);
      rawBytes[0] = rawBytes[0] ^ 0xFF;
      final tampered = EncryptedEnvelope(
        version: enc.envelope.version,
        iterations: enc.envelope.iterations,
        saltBase64: enc.envelope.saltBase64,
        nonceBase64: enc.envelope.nonceBase64,
        ciphertextBase64: base64Encode(rawBytes),
        macBase64: enc.envelope.macBase64,
      );

      await expectLater(
        crypto.decryptEnvelope(
          envelope: tampered,
          masterPassword: 'SenhaCorreta@2026',
        ),
        throwsA(isA<VaultAuthException>()),
      );
    });
  });

  group('PasswordGenerator', () {
    test('gera senhas com todos os conjuntos e sem ambíguos', () {
      final pwd = PasswordGenerator.generate(
        length: 24,
        includeLower: true,
        includeUpper: true,
        includeDigits: true,
        includeSymbols: true,
        excludeAmbiguous: true,
      );

      expect(pwd.length, 24);
      expect(RegExp(r'[a-z]').hasMatch(pwd), isTrue);
      expect(RegExp(r'[A-Z]').hasMatch(pwd), isTrue);
      expect(RegExp(r'[0-9]').hasMatch(pwd), isTrue);
      expect(RegExp(r'[^a-zA-Z0-9]').hasMatch(pwd), isTrue);
      expect(RegExp(r'[0Ol1I]').hasMatch(pwd), isFalse);

      final strength = PasswordGenerator.evaluate(pwd);
      expect(strength.level, PasswordStrengthLevel.excelente);
    });
  });

  group('VaultController (fluxo completo e proteções)', () {
    test('criação, CRUD criptografado, lock em RAM, rotação de senha e backup AEAD', () async {
      final storage = InMemoryVaultStorage();
      final controller = VaultController(
        storage: storage,
        crypto: VaultCrypto(defaultIterations: 12000),
      );
      await controller.initialize();
      expect(controller.hasVault, isFalse);

      await controller.createVault('MestraInicial#2026');
      expect(controller.isUnlocked, isTrue);

      await controller.addEntry(
        title: 'GitHub',
        username: 'dev@exemplo.com',
        password: 'SuperPassword!99',
        category: CredentialCategory.trabalho,
        favorite: true,
      );
      expect(controller.entries.length, 1);

      // Garante que o dado armazenado no storage nunca aparece em texto claro.
      final rawStored = await storage.read('cofre_senhas_encrypted_vault_v1');
      expect(rawStored, isNotNull);
      expect(rawStored, isNot(contains('SuperPassword!99')));
      expect(rawStored, isNot(contains('dev@exemplo.com')));

      // Backup criptografado.
      final backupJson = await controller.exportEncryptedBackup('BackupPass#2026');
      expect(backupJson, isNot(contains('SuperPassword!99')));

      // Rotação de senha-mestra.
      await controller.changeMasterPassword(
        currentPassword: 'MestraInicial#2026',
        newPassword: 'NovaMestraForte#2026',
      );

      // Lock limpa credenciais da memória RAM.
      controller.lock();
      expect(controller.isUnlocked, isFalse);
      expect(controller.entries, isEmpty);

      // Senha antiga não funciona mais.
      await expectLater(
        controller.unlock('MestraInicial#2026'),
        throwsA(isA<VaultAuthException>()),
      );

      // Nova senha desbloqueia e restaura os dados.
      await controller.unlock('NovaMestraForte#2026');
      expect(controller.entries.length, 1);
      expect(controller.entries.first.password, 'SuperPassword!99');

      // Importação de backup rejeita senha errada e aceita correta.
      await expectLater(
        controller.importEncryptedBackup(
          envelopeJson: backupJson,
          backupPassword: 'SenhaErradaBackup',
          replaceExisting: true,
        ),
        throwsA(isA<VaultAuthException>()),
      );

      final imported = await controller.importEncryptedBackup(
        envelopeJson: backupJson,
        backupPassword: 'BackupPass#2026',
        replaceExisting: true,
      );
      expect(imported, 1);
      controller.dispose();
    });

    test('ativa bloqueio anti-força bruta após 5 tentativas incorretas', () async {
      final storage = InMemoryVaultStorage();
      final controller = VaultController(
        storage: storage,
        crypto: VaultCrypto(defaultIterations: 12000),
      );
      await controller.initialize();
      await controller.createVault('MestraSegura#2026');
      controller.lock();

      for (var i = 0; i < 5; i++) {
        await expectLater(
          controller.unlock('TentativaErrada$i'),
          throwsA(isA<VaultAuthException>()),
        );
      }

      expect(controller.isInCooldown, isTrue);
      expect(controller.failedAttempts, 5);
      controller.dispose();
    });
  });
}
