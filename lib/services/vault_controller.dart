import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/credential_entry.dart';
import '../models/encrypted_envelope.dart';
import '../security/password_generator.dart';
import '../security/vault_crypto.dart';
import 'vault_storage.dart';

/// Controlador principal do cofre: estado de autenticação, bloqueio automático,
/// proteção contra força bruta, persistência criptografada e backup AEAD.
class VaultController extends ChangeNotifier {
  VaultController({
    VaultStorage? storage,
    VaultCrypto? crypto,
  })  : _storage = storage ?? SecureVaultStorage(),
        _crypto = crypto ?? VaultCrypto();

  static const String _vaultKey = 'cofre_senhas_encrypted_vault_v1';
  static const String _lockoutKey = 'cofre_senhas_lockout_meta_v1';
  static const String _settingsKey = 'cofre_senhas_settings_v1';

  final VaultStorage _storage;
  final VaultCrypto _crypto;

  bool _initialized = false;
  bool _hasVault = false;
  bool _unlocked = false;
  bool _busy = false;

  DerivedVaultKey? _sessionKey;
  List<CredentialEntry> _entries = [];

  int _failedAttempts = 0;
  DateTime? _lockedUntil;
  int _autoLockMinutes = 2;

  Timer? _inactivityTimer;
  Timer? _cooldownTimer;

  bool get isInitialized => _initialized;
  bool get hasVault => _hasVault;
  bool get isUnlocked => _unlocked;
  bool get isBusy => _busy;
  int get failedAttempts => _failedAttempts;
  int get autoLockMinutes => _autoLockMinutes;
  List<CredentialEntry> get entries => List.unmodifiable(_entries);

  Duration get remainingCooldown {
    if (_lockedUntil == null) return Duration.zero;
    final diff = _lockedUntil!.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  bool get isInCooldown => remainingCooldown > Duration.zero;

  /// Carrega metadados iniciais (sem descriptografar o cofre).
  Future<void> initialize() async {
    final storedVault = await _storage.read(_vaultKey);
    _hasVault = storedVault != null && storedVault.trim().isNotEmpty;

    await _loadLockoutState();
    await _loadSettings();

    _initialized = true;
    notifyListeners();
  }

  Future<void> _loadLockoutState() async {
    final raw = await _storage.read(_lockoutKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _failedAttempts = decoded['failedAttempts'] as int? ?? 0;
      final untilRaw = decoded['lockedUntil'] as String?;
      _lockedUntil = untilRaw != null ? DateTime.tryParse(untilRaw) : null;
      if (isInCooldown) {
        _startCooldownTicker();
      }
    } catch (_) {
      _failedAttempts = 0;
      _lockedUntil = null;
    }
  }

  Future<void> _saveLockoutState() async {
    await _storage.write(
      _lockoutKey,
      jsonEncode({
        'failedAttempts': _failedAttempts,
        'lockedUntil': _lockedUntil?.toIso8601String(),
      }),
    );
  }

  Future<void> _loadSettings() async {
    final raw = await _storage.read(_settingsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final minutes = decoded['autoLockMinutes'] as int?;
      if (minutes != null && minutes >= 1 && minutes <= 30) {
        _autoLockMinutes = minutes;
      }
    } catch (_) {
      _autoLockMinutes = 2;
    }
  }

  Future<void> setAutoLockMinutes(int minutes) async {
    _autoLockMinutes = minutes.clamp(1, 30);
    await _storage.write(
      _settingsKey,
      jsonEncode({'autoLockMinutes': _autoLockMinutes}),
    );
    if (_unlocked) {
      registerActivity();
    }
    notifyListeners();
  }

  /// Cria o cofre inicial no primeiro acesso usando a senha-mestra definida pelo usuário.
  Future<void> createVault(String masterPassword) async {
    if (masterPassword.length < 8) {
      throw const VaultAuthException(
        'A senha-mestra deve ter pelo menos 8 caracteres.',
      );
    }

    _setBusy(true);
    try {
      final payload = _serializeEntries(const []);
      final result = await _crypto.encryptWithPassword(
        plaintextJson: payload,
        masterPassword: masterPassword,
      );

      await _storage.write(_vaultKey, result.envelope.toJsonString());
      _sessionKey?.wipe();
      _sessionKey = result.derivedKey;
      _entries = [];
      _hasVault = true;
      _unlocked = true;
      _failedAttempts = 0;
      _lockedUntil = null;
      await _saveLockoutState();
      registerActivity();
    } finally {
      _setBusy(false);
    }
  }

  /// Desbloqueia o cofre validando a senha-mestra via MAC do AES-256-GCM.
  Future<void> unlock(String masterPassword) async {
    if (isInCooldown) {
      final secs = remainingCooldown.inSeconds + 1;
      throw VaultAuthException(
        'Muitas tentativas incorretas. Aguarde ${secs}s para tentar novamente.',
      );
    }

    final rawEnvelope = await _storage.read(_vaultKey);
    if (rawEnvelope == null || rawEnvelope.isEmpty) {
      throw const VaultAuthException('Nenhum cofre encontrado neste dispositivo.');
    }

    _setBusy(true);
    try {
      final envelope = EncryptedEnvelope.fromJsonString(rawEnvelope);
      final decrypted = await _crypto.decryptEnvelope(
        envelope: envelope,
        masterPassword: masterPassword,
      );

      _entries = _deserializeEntries(decrypted.plaintextJson);
      _sessionKey?.wipe();
      _sessionKey = decrypted.derivedKey;
      _unlocked = true;
      _failedAttempts = 0;
      _lockedUntil = null;
      _cooldownTimer?.cancel();
      await _saveLockoutState();
      registerActivity();
    } on VaultAuthException {
      await _recordFailedAttempt();
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _recordFailedAttempt() async {
    _failedAttempts += 1;
    if (_failedAttempts >= 5) {
      final backoffSeconds = _failedAttempts == 5
          ? 30
          : _failedAttempts == 6
              ? 60
              : 120;
      _lockedUntil = DateTime.now().add(Duration(seconds: backoffSeconds));
      _startCooldownTicker();
    }
    await _saveLockoutState();
    notifyListeners();
  }

  void _startCooldownTicker() {
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!isInCooldown) {
        timer.cancel();
      }
      notifyListeners();
    });
  }

  /// Tranca o cofre imediatamente, limpando chave derivada e senhas da memória RAM.
  void lock() {
    _inactivityTimer?.cancel();
    _sessionKey?.wipe();
    _sessionKey = null;
    _entries = [];
    _unlocked = false;
    notifyListeners();
  }

  /// Renova o temporizador de bloqueio automático por inatividade.
  void registerActivity() {
    if (!_unlocked) return;
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(Duration(minutes: _autoLockMinutes), lock);
  }

  Future<void> addEntry({
    required String title,
    required String username,
    required String password,
    required CredentialCategory category,
    String url = '',
    String notes = '',
    bool favorite = false,
  }) async {
    _ensureUnlocked();
    final now = DateTime.now();
    final entry = CredentialEntry(
      id: PasswordGenerator.randomId(),
      title: title.trim(),
      username: username.trim(),
      password: password,
      category: category,
      url: url.trim(),
      notes: notes.trim(),
      favorite: favorite,
      createdAt: now,
      updatedAt: now,
    );

    _entries = [entry, ..._entries];
    await _persistUnlockedVault();
  }

  Future<void> updateEntry(CredentialEntry updated) async {
    _ensureUnlocked();
    final index = _entries.indexWhere((e) => e.id == updated.id);
    if (index == -1) return;

    final next = List<CredentialEntry>.from(_entries);
    next[index] = updated.copyWith(updatedAt: DateTime.now());
    _entries = next;
    await _persistUnlockedVault();
  }

  Future<void> toggleFavorite(String id) async {
    _ensureUnlocked();
    final index = _entries.indexWhere((e) => e.id == id);
    if (index == -1) return;
    await updateEntry(_entries[index].copyWith(favorite: !_entries[index].favorite));
  }

  Future<void> deleteEntry(String id) async {
    _ensureUnlocked();
    _entries = _entries.where((e) => e.id != id).toList();
    await _persistUnlockedVault();
  }

  /// Altera a senha-mestra re-criptografando todo o cofre com novo salt e nonce.
  Future<void> changeMasterPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _ensureUnlocked();
    if (newPassword.length < 8) {
      throw const VaultAuthException(
        'A nova senha-mestra deve ter pelo menos 8 caracteres.',
      );
    }

    final rawEnvelope = await _storage.read(_vaultKey);
    if (rawEnvelope == null) {
      throw const VaultAuthException('Cofre não encontrado.');
    }

    _setBusy(true);
    try {
      // Valida a senha atual antes de rotacionar a chave.
      final envelope = EncryptedEnvelope.fromJsonString(rawEnvelope);
      final check = await _crypto.decryptEnvelope(
        envelope: envelope,
        masterPassword: currentPassword,
      );
      check.derivedKey.wipe();

      final payload = _serializeEntries(_entries);
      final rotated = await _crypto.encryptWithPassword(
        plaintextJson: payload,
        masterPassword: newPassword,
      );

      await _storage.write(_vaultKey, rotated.envelope.toJsonString());
      _sessionKey?.wipe();
      _sessionKey = rotated.derivedKey;
      registerActivity();
    } finally {
      _setBusy(false);
    }
  }

  /// Gera um backup JSON criptografado (AES-256-GCM + PBKDF2) com salt e nonce inéditos.
  Future<String> exportEncryptedBackup(String backupPassword) async {
    _ensureUnlocked();
    if (backupPassword.length < 8) {
      throw const VaultAuthException(
        'Defina uma senha de pelo menos 8 caracteres para proteger o backup.',
      );
    }

    final payload = _serializeEntries(_entries);
    final encrypted = await _crypto.encryptWithPassword(
      plaintextJson: payload,
      masterPassword: backupPassword,
    );
    encrypted.derivedKey.wipe();
    registerActivity();
    return encrypted.envelope.toJsonString(pretty: true);
  }

  /// Importa credenciais de um backup criptografado após autenticar com a senha do backup.
  Future<int> importEncryptedBackup({
    required String envelopeJson,
    required String backupPassword,
    required bool replaceExisting,
  }) async {
    _ensureUnlocked();
    final envelope = EncryptedEnvelope.fromJsonString(envelopeJson);
    final decrypted = await _crypto.decryptEnvelope(
      envelope: envelope,
      masterPassword: backupPassword,
    );
    decrypted.derivedKey.wipe();

    final imported = _deserializeEntries(decrypted.plaintextJson);

    if (replaceExisting) {
      _entries = imported;
    } else {
      final existingById = {for (final item in _entries) item.id: item};
      for (final item in imported) {
        existingById[item.id] = item;
      }
      _entries = existingById.values.toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    }

    await _persistUnlockedVault();
    return imported.length;
  }

  /// Apaga completamente o cofre local (usado em reset consciente pelo usuário).
  Future<void> resetVault() async {
    lock();
    await _storage.delete(_vaultKey);
    await _storage.delete(_lockoutKey);
    _hasVault = false;
    _failedAttempts = 0;
    _lockedUntil = null;
    notifyListeners();
  }

  Future<void> _persistUnlockedVault() async {
    final key = _sessionKey;
    if (key == null) {
      throw const VaultAuthException('Cofre bloqueado.');
    }
    final payload = _serializeEntries(_entries);
    final envelope = await _crypto.encryptWithDerivedKey(
      plaintextJson: payload,
      derivedKey: key,
    );
    await _storage.write(_vaultKey, envelope.toJsonString());
    registerActivity();
    notifyListeners();
  }

  void _ensureUnlocked() {
    if (!_unlocked || _sessionKey == null) {
      throw const VaultAuthException('Desbloqueie o cofre para continuar.');
    }
  }

  String _serializeEntries(List<CredentialEntry> items) {
    return jsonEncode({
      'schemaVersion': 1,
      'entries': items.map((e) => e.toJson()).toList(),
    });
  }

  List<CredentialEntry> _deserializeEntries(String plaintextJson) {
    final decoded = jsonDecode(plaintextJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Payload interno do cofre inválido.');
    }
    final rawList = decoded['entries'];
    if (rawList is! List) return [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(CredentialEntry.fromJson)
        .toList();
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _inactivityTimer?.cancel();
    _cooldownTimer?.cancel();
    _sessionKey?.wipe();
    super.dispose();
  }
}
