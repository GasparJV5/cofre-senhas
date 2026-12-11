import 'package:flutter/material.dart';

import '../services/vault_controller.dart';
import 'widgets/strength_meter.dart';

/// Tela de criação do cofre (primeiro acesso) e desbloqueio seguro.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.controller,
  });

  final VaultController controller;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    setState(() => _error = null);
    final password = _passCtrl.text;

    if (!widget.controller.hasVault) {
      if (password.length < 8) {
        setState(
          () => _error = 'Defina uma senha-mestra com pelo menos 8 caracteres.',
        );
        return;
      }
      if (password != _confirmCtrl.text) {
        setState(() => _error = 'As senhas informadas não coincidem.');
        return;
      }
      try {
        await widget.controller.createVault(password);
        _passCtrl.clear();
        _confirmCtrl.clear();
      } catch (e) {
        setState(() => _error = e.toString());
      }
      return;
    }

    if (password.isEmpty) {
      setState(() => _error = 'Digite sua senha-mestra para desbloquear.');
      return;
    }

    try {
      await widget.controller.unlock(password);
      _passCtrl.clear();
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apagar cofre local?'),
        content: const Text(
          'Esta ação apaga permanentemente todas as credenciais criptografadas deste dispositivo para criar um novo cofre do zero.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Apagar tudo'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.controller.resetVault();
      _passCtrl.clear();
      _confirmCtrl.clear();
      setState(() => _error = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final isSetup = !ctrl.hasVault;
    final cooldown = ctrl.remainingCooldown;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        size: 56,
                        color: Color(0xFF38BDF8),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Cofre de Senhas',
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isSetup
                            ? 'Primeiro acesso: crie sua senha-mestra para proteger o cofre.'
                            : 'Digite sua senha-mestra para desbloquear o cofre.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 22),
                      TextField(
                        controller: _passCtrl,
                        obscureText: _obscure,
                        enabled: !ctrl.isBusy && !ctrl.isInCooldown,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) {
                          if (!isSetup) _handleSubmit();
                        },
                        decoration: InputDecoration(
                          labelText: isSetup
                              ? 'Nova senha-mestra (mín. 8 caracteres)'
                              : 'Senha-mestra',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      if (isSetup) ...[
                        const SizedBox(height: 10),
                        StrengthMeter(password: _passCtrl.text),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _confirmCtrl,
                          obscureText: _obscure,
                          enabled: !ctrl.isBusy,
                          onSubmitted: (_) => _handleSubmit(),
                          decoration: const InputDecoration(
                            labelText: 'Confirmar senha-mestra',
                            prefixIcon: Icon(Icons.check_circle_outline),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.amber.withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Text(
                            'Zero-Knowledge: sua senha-mestra não é salva nem enviada para servidores. Se esquecê-la, não há como recuperar o cofre.',
                            style: TextStyle(fontSize: 11, color: Colors.amber),
                          ),
                        ),
                      ],
                      if (ctrl.isInCooldown) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Proteção anti-força bruta ativa. Tente novamente em ${cooldown.inSeconds + 1}s.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.redAccent,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: (ctrl.isBusy || ctrl.isInCooldown)
                            ? null
                            : _handleSubmit,
                        icon: ctrl.isBusy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(
                                isSetup ? Icons.shield_outlined : Icons.lock_open,
                              ),
                        label: Text(
                          isSetup ? 'Criar cofre protegido' : 'Desbloquear',
                        ),
                      ),
                      if (!isSetup) ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: ctrl.isBusy ? null : _confirmReset,
                          child: const Text(
                            'Esqueci a senha (apagar e criar novo cofre)',
                            style: TextStyle(fontSize: 12, color: Colors.white54),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
