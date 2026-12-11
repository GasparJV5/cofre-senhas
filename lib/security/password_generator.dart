import 'dart:math';

/// Níveis de força avaliados para senha-mestra e senhas geradas.
enum PasswordStrengthLevel {
  fraca('Fraca', 0.25),
  media('Média', 0.5),
  forte('Forte', 0.78),
  excelente('Excelente', 1.0);

  const PasswordStrengthLevel(this.label, this.progress);

  final String label;
  final double progress;
}

class PasswordStrength {
  const PasswordStrength({
    required this.level,
    required this.entropyBits,
    required this.feedback,
  });

  final PasswordStrengthLevel level;
  final double entropyBits;
  final String feedback;
}

/// Gerador criptograficamente seguro (CSPRNG) e avaliador de força de senhas.
class PasswordGenerator {
  PasswordGenerator._();

  static const String _lower = 'abcdefghijklmnopqrstuvwxyz';
  static const String _lowerClean = 'abcdefghijkmnopqrstuvwxyz';
  static const String _upper = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const String _upperClean = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
  static const String _digits = '0123456789';
  static const String _digitsClean = '23456789';
  static const String _symbols = r'!@#$%^&*()-_=+[]{};:,.?';

  static final Random _secureRandom = Random.secure();

  /// Gera uma senha forte usando `Random.secure()` garantindo ao menos
  /// um caractere de cada conjunto habilitado e embaralhamento Fisher-Yates.
  static String generate({
    int length = 16,
    bool includeLower = true,
    bool includeUpper = true,
    bool includeDigits = true,
    bool includeSymbols = true,
    bool excludeAmbiguous = true,
  }) {
    final safeLength = length.clamp(8, 64);
    final pools = <String>[];

    if (includeLower) pools.add(excludeAmbiguous ? _lowerClean : _lower);
    if (includeUpper) pools.add(excludeAmbiguous ? _upperClean : _upper);
    if (includeDigits) pools.add(excludeAmbiguous ? _digitsClean : _digits);
    if (includeSymbols) pools.add(_symbols);

    if (pools.isEmpty) {
      pools.add(_lowerClean);
      pools.add(_upperClean);
      pools.add(_digitsClean);
    }

    final chars = <String>[];
    for (final pool in pools) {
      chars.add(pool[_secureRandom.nextInt(pool.length)]);
    }

    final combined = pools.join();
    while (chars.length < safeLength) {
      chars.add(combined[_secureRandom.nextInt(combined.length)]);
    }

    // Embaralhamento Fisher-Yates com CSPRNG.
    for (var i = chars.length - 1; i > 0; i--) {
      final j = _secureRandom.nextInt(i + 1);
      final tmp = chars[i];
      chars[i] = chars[j];
      chars[j] = tmp;
    }

    return chars.join();
  }

  /// Gera um identificador aleatório em hexadecimal (128 bits).
  static String randomId() {
    final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Estima a força de uma senha com base no tamanho e diversidade do alfabeto.
  static PasswordStrength evaluate(String password) {
    if (password.isEmpty) {
      return const PasswordStrength(
        level: PasswordStrengthLevel.fraca,
        entropyBits: 0,
        feedback: 'Informe uma senha com pelo menos 8 caracteres.',
      );
    }

    var poolSize = 0;
    final hasLower = RegExp(r'[a-z]').hasMatch(password);
    final hasUpper = RegExp(r'[A-Z]').hasMatch(password);
    final hasDigits = RegExp(r'[0-9]').hasMatch(password);
    final hasSymbols = RegExp(r'[^a-zA-Z0-9]').hasMatch(password);

    if (hasLower) poolSize += 26;
    if (hasUpper) poolSize += 26;
    if (hasDigits) poolSize += 10;
    if (hasSymbols) poolSize += 24;

    final entropy = poolSize > 0
        ? password.length * (log(poolSize) / ln2)
        : 0.0;

    if (password.length < 8 || entropy < 40) {
      return PasswordStrength(
        level: PasswordStrengthLevel.fraca,
        entropyBits: entropy,
        feedback: 'Use 10+ caracteres combinando letras, números e símbolos.',
      );
    }
    if (entropy < 60) {
      return PasswordStrength(
        level: PasswordStrengthLevel.media,
        entropyBits: entropy,
        feedback: 'Razoável — adicione mais caracteres ou símbolos para reforçar.',
      );
    }
    if (entropy < 80) {
      return PasswordStrength(
        level: PasswordStrengthLevel.forte,
        entropyBits: entropy,
        feedback: 'Senha forte para proteção do cofre.',
      );
    }
    return PasswordStrength(
      level: PasswordStrengthLevel.excelente,
      entropyBits: entropy,
      feedback: 'Excelente entropia criptográfica.',
    );
  }
}
