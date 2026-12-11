import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../security/password_generator.dart';
import 'strength_meter.dart';

/// Modal de geração de senhas fortes via CSPRNG (`Random.secure`).
class GeneratorDialog extends StatefulWidget {
  const GeneratorDialog({
    super.key,
    this.selectMode = false,
  });

  final bool selectMode;

  @override
  State<GeneratorDialog> createState() => _GeneratorDialogState();
}

class _GeneratorDialogState extends State<GeneratorDialog> {
  double _length = 18;
  bool _lower = true;
  bool _upper = true;
  bool _digits = true;
  bool _symbols = true;
  bool _excludeAmbiguous = true;
  late String _generated;

  @override
  void initState() {
    super.initState();
    _generated = _buildPassword();
  }

  String _buildPassword() {
    return PasswordGenerator.generate(
      length: _length.round(),
      includeLower: _lower,
      includeUpper: _upper,
      includeDigits: _digits,
      includeSymbols: _symbols,
      excludeAmbiguous: _excludeAmbiguous,
    );
  }

  void _regenerate() {
    setState(() => _generated = _buildPassword());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.auto_awesome, size: 22),
          SizedBox(width: 8),
          Text('Gerador Seguro'),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B1220),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        _generated,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Gerar outra',
                      onPressed: _regenerate,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              StrengthMeter(password: _generated),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Comprimento'),
                  Text(
                    '${_length.round()} caracteres',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              Slider(
                value: _length,
                min: 8,
                max: 48,
                divisions: 40,
                onChanged: (v) {
                  setState(() {
                    _length = v;
                    _generated = _buildPassword();
                  });
                },
              ),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Letras minúsculas (a-z)'),
                value: _lower,
                onChanged: (v) {
                  setState(() {
                    _lower = v;
                    _generated = _buildPassword();
                  });
                },
              ),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Letras maiúsculas (A-Z)'),
                value: _upper,
                onChanged: (v) {
                  setState(() {
                    _upper = v;
                    _generated = _buildPassword();
                  });
                },
              ),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Números (0-9)'),
                value: _digits,
                onChanged: (v) {
                  setState(() {
                    _digits = v;
                    _generated = _buildPassword();
                  });
                },
              ),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Símbolos (!@#\$%&*)'),
                value: _symbols,
                onChanged: (v) {
                  setState(() {
                    _symbols = v;
                    _generated = _buildPassword();
                  });
                },
              ),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Evitar caracteres ambíguos (0, O, l, 1, I)'),
                value: _excludeAmbiguous,
                onChanged: (v) {
                  setState(() {
                    _excludeAmbiguous = v;
                    _generated = _buildPassword();
                  });
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Fechar'),
        ),
        if (widget.selectMode)
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(_generated),
            icon: const Icon(Icons.check),
            label: const Text('Usar senha'),
          )
        else
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: _generated));
              if (context.mounted) {
                Navigator.of(context).pop(_generated);
              }
            },
            icon: const Icon(Icons.copy),
            label: const Text('Copiar'),
          ),
      ],
    );
  }
}
