import 'package:flutter/material.dart';

import '../../security/password_generator.dart';

/// Barra visual de força e entropia estimada para senhas.
class StrengthMeter extends StatelessWidget {
  const StrengthMeter({
    super.key,
    required this.password,
  });

  final String password;

  Color _colorFor(PasswordStrengthLevel level) {
    return switch (level) {
      PasswordStrengthLevel.fraca => const Color(0xFFEF4444),
      PasswordStrengthLevel.media => const Color(0xFFF59E0B),
      PasswordStrengthLevel.forte => const Color(0xFF38BDF8),
      PasswordStrengthLevel.excelente => const Color(0xFF10B981),
    };
  }

  @override
  Widget build(BuildContext context) {
    final strength = PasswordGenerator.evaluate(password);
    final color = _colorFor(strength.level);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: password.isEmpty ? 0 : strength.level.progress,
            minHeight: 7,
            backgroundColor: Colors.white12,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Força: ${strength.level.label}',
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (password.isNotEmpty)
              Text(
                '~${strength.entropyBits.round()} bits',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          strength.feedback,
          style: const TextStyle(color: Colors.white60, fontSize: 11),
        ),
      ],
    );
  }
}
