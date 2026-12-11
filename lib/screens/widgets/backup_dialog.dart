import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/vault_controller.dart';

/// Modal de exportação e importação de backup 100% criptografado (AES-256-GCM).
class BackupDialog extends StatefulWidget {
  const BackupDialog({
    super.key,
    required this.controller,
  });

  final VaultController controller;

  @override
  State<BackupDialog> createState() => _BackupDialogState();
}

class _BackupDialogState extends State<BackupDialog> {
  final _exportPassCtrl = TextEditingController();
  final _importPassCtrl = TextEditingController();
  final _importJsonCtrl = TextEditingController();

  String? _exportedEnvelope;
  bool _replaceExisting = false;
  bool _busy = false;
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _exportPassCtrl.dispose();
    _importPassCtrl.dispose();
    _importJsonCtrl.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    setState(() {
      _busy = true;
      _message = null;
      _isError = false;
    });
    try {
      final json = await widget.controller.exportEncryptedBackup(
        _exportPassCtrl.text,
      );
      setState(() {
        _exportedEnvelope = json;
        _message = 'Backup criptografado gerado com sucesso.';
      });
    } catch (e) {
      setState(() {
        _message = e.toString();
        _isError = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    setState(() {
      _busy = true;
      _message = null;
      _isError = false;
    });
    try {
      final count = await widget.controller.importEncryptedBackup(
        envelopeJson: _importJsonCtrl.text.trim(),
        backupPassword: _importPassCtrl.text,
        replaceExisting: _replaceExisting,
      );
      setState(() {
        _message = '$count credencial(is) importada(s) e re-criptografada(s).';
        _importJsonCtrl.clear();
        _importPassCtrl.clear();
      });
    } catch (e) {
      setState(() {
        _message = e.toString();
        _isError = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.enhanced_encryption_outlined),
            SizedBox(width: 8),
            Text('Backup Criptografado'),
          ],
        ),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TabBar(
                tabs: [
                  Tab(text: 'Exportar'),
                  Tab(text: 'Importar'),
                ],
              ),
              const SizedBox(height: 12),
              if (_message != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _isError
                        ? Colors.red.withValues(alpha: 0.15)
                        : Colors.green.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _message!,
                    style: TextStyle(
                      color: _isError ? Colors.redAccent : Colors.greenAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SizedBox(
                height: 290,
                child: TabBarView(
                  children: [
                    SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'O backup nunca é exportado em texto claro. Defina uma senha (8+ caracteres) para cifrar o envelope JSON.',
                            style: TextStyle(fontSize: 12, color: Colors.white70),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _exportPassCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Senha de proteção do backup',
                              prefixIcon: Icon(Icons.key),
                            ),
                          ),
                          const SizedBox(height: 10),
                          FilledButton.icon(
                            onPressed: _busy ? null : _export,
                            icon: const Icon(Icons.lock_outline),
                            label: const Text('Gerar backup criptografado'),
                          ),
                          if (_exportedEnvelope != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              height: 110,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0B1220),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: SingleChildScrollView(
                                child: SelectableText(
                                  _exportedEnvelope!,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: _exportedEnvelope!),
                                );
                                if (mounted) {
                                  setState(() {
                                    _message =
                                        'Envelope criptografado copiado! Salve em local seguro.';
                                    _isError = false;
                                  });
                                }
                              },
                              icon: const Icon(Icons.copy),
                              label: const Text('Copiar JSON criptografado'),
                            ),
                          ],
                        ],
                      ),
                    ),
                    SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _importJsonCtrl,
                            maxLines: 5,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Cole o JSON do backup criptografado',
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _importPassCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Senha usada ao gerar o backup',
                              prefixIcon: Icon(Icons.key),
                            ),
                          ),
                          CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            value: _replaceExisting,
                            title: const Text(
                              'Substituir todas as senhas atuais',
                              style: TextStyle(fontSize: 13),
                            ),
                            onChanged: (v) =>
                                setState(() => _replaceExisting = v ?? false),
                          ),
                          FilledButton.icon(
                            onPressed: _busy ? null : _import,
                            icon: const Icon(Icons.download_done),
                            label: const Text('Validar e importar'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }
}
