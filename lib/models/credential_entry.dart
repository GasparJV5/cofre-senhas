import 'package:flutter/material.dart';

/// Categorias suportadas para organização das credenciais no cofre.
enum CredentialCategory {
  geral('Geral', Icons.vpn_key_outlined),
  trabalho('Trabalho', Icons.work_outline),
  bancos('Bancos', Icons.account_balance_outlined),
  email('E-mail', Icons.mail_outline),
  redes('Redes Sociais', Icons.public_outlined),
  pessoal('Pessoal', Icons.person_outline);

  const CredentialCategory(this.label, this.icon);

  final String label;
  final IconData icon;

  static CredentialCategory fromName(String? value) {
    return CredentialCategory.values.firstWhere(
      (cat) => cat.name == value,
      orElse: () => CredentialCategory.geral,
    );
  }
}

/// Registro imutável de credencial armazenado dentro do cofre criptografado.
class CredentialEntry {
  const CredentialEntry({
    required this.id,
    required this.title,
    required this.username,
    required this.password,
    required this.category,
    required this.createdAt,
    required this.updatedAt,
    this.url = '',
    this.notes = '',
    this.favorite = false,
  });

  final String id;
  final String title;
  final String username;
  final String password;
  final CredentialCategory category;
  final String url;
  final String notes;
  final bool favorite;
  final DateTime createdAt;
  final DateTime updatedAt;

  CredentialEntry copyWith({
    String? id,
    String? title,
    String? username,
    String? password,
    CredentialCategory? category,
    String? url,
    String? notes,
    bool? favorite,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CredentialEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      username: username ?? this.username,
      password: password ?? this.password,
      category: category ?? this.category,
      url: url ?? this.url,
      notes: notes ?? this.notes,
      favorite: favorite ?? this.favorite,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'username': username,
      'password': password,
      'category': category.name,
      'url': url,
      'notes': notes,
      'favorite': favorite,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory CredentialEntry.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return CredentialEntry(
      id: (json['id'] as String?)?.trim().isNotEmpty == true
          ? (json['id'] as String).trim()
          : now.microsecondsSinceEpoch.toString(),
      title: (json['title'] as String? ?? '').trim(),
      username: (json['username'] as String? ?? '').trim(),
      password: json['password'] as String? ?? '',
      category: CredentialCategory.fromName(json['category'] as String?),
      url: (json['url'] as String? ?? '').trim(),
      notes: (json['notes'] as String? ?? '').trim(),
      favorite: json['favorite'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? now,
    );
  }
}
