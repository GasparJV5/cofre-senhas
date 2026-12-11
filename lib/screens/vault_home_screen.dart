import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/credential_entry.dart';
import '../services/vault_controller.dart';
import 'widgets/backup_dialog.dart';
import 'widgets/change_password_dialog.dart';
import 'widgets/credential_editor_sheet.dart';
import 'widgets/generator_dialog.dart';

/// Tela principal do cofre desbloqueado com busca, filtros, cópia com auto-limpeza
/// e controle de bloqueio rápido.
class VaultHomeScreen extends StatefulWidget {
  const VaultHomeScreen({
    super.key,
    required this.controller,
  });

  final VaultController controller;

  @override
  State<VaultHomeScreen> createState() => _VaultHomeScreenState();
}

class _VaultHomeScreenState extends State<VaultHomeScreen> {
  final _searchCtrl = TextEditingController();
  final Set<String> _revealedIds = {};

  CredentialCategory? _selectedCategory;
  bool _onlyFavorites = false;

  Timer? _clipboardClearTimer;
  String? _lastCopiedSecret;

  @override
  void dispose() {
    _clipboardClearTimer?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  List<CredentialEntry> _filteredEntries() {
    final term = _searchCtrl.text.trim().toLowerCase();
    return widget.controller.entries.where((entry) {
      if (_onlyFavorites && !entry.favorite) return false;
      if (_selectedCategory != null && entry.category != _selectedCategory) {
        return false;
      }
      if (term.isEmpty) return true;
      return entry.title.toLowerCase().contains(term) ||
          entry.username.toLowerCase().contains(term) ||
          entry.category.label.toLowerCase().contains(term) ||
          entry.notes.toLowerCase().contains(term);
    }).toList();
  }

  Future<void> _copySecret(String value, {required bool isPassword}) async {
    widget.controller.registerActivity();
    await Clipboard.setData(ClipboardData(text: value));

    if (isPassword) {
      _lastCopiedSecret = value;
      _clipboardClearTimer?.cancel();
      _clipboardClearTimer = Timer(const Duration(seconds: 30), () async {
        final current = await Clipboard.getData(Clipboard.kTextPlain);
        if (current?.text == _lastCopiedSecret) {
          await Clipboard.setData(const ClipboardData(text: ''));
        }
        _lastCopiedSecret = null;
      });
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isPassword
              ? 'Senha copiada. A área de transferência será limpa em 30s.'
              : 'Login copiado para a área de transferência.',
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _openEditor([CredentialEntry? existing]) async {
    widget.controller.registerActivity();
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => CredentialEditorSheet(
        existing: existing,
        onSave: ({
          required String title,
          required String username,
          required String password,
          required CredentialCategory category,
          required String url,
          required String notes,
          required bool favorite,
        }) async {
          if (existing == null) {
            await widget.controller.addEntry(
              title: title,
              username: username,
              password: password,
              category: category,
              url: url,
              notes: notes,
              favorite: favorite,
            );
          } else {
            await widget.controller.updateEntry(
              existing.copyWith(
                title: title.trim(),
                username: username.trim(),
                password: password,
                category: category,
                url: url.trim(),
                notes: notes.trim(),
                favorite: favorite,
              ),
            );
          }
        },
      ),
    );
  }

  Future<void> _confirmDelete(CredentialEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir credencial?'),
        content: Text('Deseja remover "${entry.title}" permanentemente do cofre?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _revealedIds.remove(entry.id);
      await widget.controller.deleteEntry(entry.id);
    }
  }

  Future<void> _openAutoLockDialog() async {
    final current = widget.controller.autoLockMinutes;
    final selected = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Bloqueio por inatividade'),
        children: [1, 2, 5, 10].map((min) {
          return SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop(min),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('$min minuto(s)'),
                if (min == current)
                  const Icon(Icons.check, color: Color(0xFF38BDF8)),
              ],
            ),
          );
        }).toList(),
      ),
    );
    if (selected != null) {
      await widget.controller.setAutoLockMinutes(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredEntries();
    final total = widget.controller.entries.length;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => widget.controller.registerActivity(),
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              const Icon(Icons.shield_outlined, color: Color(0xFF38BDF8)),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Cofre de Senhas',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '$total registro(s) protegido(s)',
                    style: const TextStyle(fontSize: 11, color: Colors.white60),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Gerador de senhas',
              onPressed: () async {
                final copied = await showDialog<String>(
                  context: context,
                  builder: (_) => const GeneratorDialog(),
                );
                if (copied != null && mounted) {
                  await _copySecret(copied, isPassword: true);
                }
              },
              icon: const Icon(Icons.auto_awesome),
            ),
            IconButton(
              tooltip: 'Trancar cofre agora',
              onPressed: () {
                _revealedIds.clear();
                widget.controller.lock();
              },
              icon: const Icon(Icons.lock_outline),
            ),
            PopupMenuButton<String>(
              onSelected: (action) async {
                if (action == 'backup') {
                  await showDialog<void>(
                    context: context,
                    builder: (_) => BackupDialog(controller: widget.controller),
                  );
                } else if (action == 'change_password') {
                  final messenger = ScaffoldMessenger.of(context);
                  final changed = await showDialog<bool>(
                    context: context,
                    builder: (_) =>
                        ChangePasswordDialog(controller: widget.controller),
                  );
                  if (changed == true && mounted) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Senha-mestra alterada e cofre re-criptografado.',
                        ),
                      ),
                    );
                  }
                } else if (action == 'autolock') {
                  await _openAutoLockDialog();
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'backup',
                  child: ListTile(
                    dense: true,
                    leading: Icon(Icons.enhanced_encryption_outlined),
                    title: Text('Backup criptografado'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'change_password',
                  child: ListTile(
                    dense: true,
                    leading: Icon(Icons.vpn_key_outlined),
                    title: Text('Trocar senha-mestra'),
                  ),
                ),
                PopupMenuItem(
                  value: 'autolock',
                  child: ListTile(
                    dense: true,
                    leading: const Icon(Icons.timer_outlined),
                    title: Text(
                      'Auto-bloqueio (${widget.controller.autoLockMinutes} min)',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openEditor(),
          icon: const Icon(Icons.add),
          label: const Text('Nova senha'),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Buscar por serviço, login ou nota...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchCtrl.text.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.clear),
                            ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: const Text('Favoritos'),
                          avatar: Icon(
                            _onlyFavorites ? Icons.star : Icons.star_border,
                            size: 16,
                          ),
                          selected: _onlyFavorites,
                          onSelected: (v) => setState(() => _onlyFavorites = v),
                        ),
                      ),
                      ...CredentialCategory.values.map((cat) {
                        final selected = _selectedCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(cat.label),
                            avatar: Icon(cat.icon, size: 16),
                            selected: selected,
                            onSelected: (v) => setState(
                              () => _selectedCategory = v ? cat : null,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.lock_outline,
                                  size: 48,
                                  color: Colors.white24,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  total == 0
                                      ? 'Seu cofre está vazio.\nToque em "Nova senha" para adicionar sua primeira credencial criptografada.'
                                      : 'Nenhuma credencial corresponde aos filtros.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white60),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          itemCount: items.length,
                          itemBuilder: (_, index) => _buildCard(items[index]),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(CredentialEntry entry) {
    final revealed = _revealedIds.contains(entry.id);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF1E293B),
          child: Icon(entry.category.icon, color: const Color(0xFF38BDF8)),
        ),
        title: Text(
          entry.title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${entry.username} · ${entry.category.label}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white60, fontSize: 12),
        ),
        trailing: IconButton(
          tooltip: 'Favoritar',
          onPressed: () => widget.controller.toggleFavorite(entry.id),
          icon: Icon(
            entry.favorite ? Icons.star : Icons.star_border,
            color: entry.favorite ? Colors.amber : Colors.white38,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        children: [
          const Divider(height: 16),
          _infoRow(
            label: 'Login',
            value: entry.username,
            onCopy: () => _copySecret(entry.username, isPassword: false),
          ),
          const SizedBox(height: 8),
          _infoRow(
            label: 'Senha',
            value: revealed ? entry.password : '••••••••••••',
            monospace: revealed,
            trailing: IconButton(
              tooltip: revealed ? 'Ocultar senha' : 'Revelar senha',
              onPressed: () {
                setState(() {
                  if (revealed) {
                    _revealedIds.remove(entry.id);
                  } else {
                    _revealedIds.add(entry.id);
                  }
                });
              },
              icon: Icon(
                revealed
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
              ),
            ),
            onCopy: () => _copySecret(entry.password, isPassword: true),
          ),
          if (entry.url.isNotEmpty) ...[
            const SizedBox(height: 8),
            _infoRow(label: 'URL', value: entry.url),
          ],
          if (entry.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            _infoRow(label: 'Notas', value: entry.notes),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () => _openEditor(entry),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Editar'),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                onPressed: () => _confirmDelete(entry),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Excluir'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow({
    required String label,
    required String value,
    bool monospace = false,
    Widget? trailing,
    VoidCallback? onCopy,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 56,
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: SelectableText(
            value,
            style: TextStyle(
              fontFamily: monospace ? 'monospace' : null,
              fontSize: 14,
            ),
          ),
        ),
        ?trailing,
        if (onCopy != null)
          IconButton(
            tooltip: 'Copiar $label',
            onPressed: onCopy,
            icon: const Icon(Icons.copy_outlined, size: 18),
          ),
      ],
    );
  }
}
