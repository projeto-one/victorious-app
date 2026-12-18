import 'package:flutter/material.dart';

import '../theme.dart';

/// Regras de senha iguais às configuradas no Supabase
/// (mínimo 6 caracteres, com maiúscula, minúscula, número e caractere especial).
class PasswordRules {
  static const minLength = 6;

  static final List<(String, bool Function(String))> rules = [
    ('Pelo menos $minLength caracteres', (p) => p.length >= minLength),
    ('Uma letra maiúscula', (p) => RegExp(r'[A-Z]').hasMatch(p)),
    ('Uma letra minúscula', (p) => RegExp(r'[a-z]').hasMatch(p)),
    ('Um número', (p) => RegExp(r'[0-9]').hasMatch(p)),
    ('Um caractere especial (ex.: ! @ # \$ %)', (p) => RegExp(r'[^A-Za-z0-9]').hasMatch(p)),
  ];

  /// Mensagem dizendo exatamente o que falta, ou null se a senha está ok.
  static String? validate(String? value) {
    final p = value ?? '';
    final missing = <String>[];
    if (p.length < minLength) missing.add('pelo menos $minLength caracteres');
    if (!RegExp(r'[A-Z]').hasMatch(p)) missing.add('uma letra maiúscula');
    if (!RegExp(r'[a-z]').hasMatch(p)) missing.add('uma letra minúscula');
    if (!RegExp(r'[0-9]').hasMatch(p)) missing.add('um número');
    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(p)) missing.add('um caractere especial');
    if (missing.isEmpty) return null;
    if (missing.length == 1) return 'Falta ${missing.first} na senha.';
    final last = missing.removeLast();
    return 'Falta ${missing.join(', ')} e $last na senha.';
  }
}

/// Lista que vai ficando verde conforme a pessoa digita a senha.
class PasswordChecklist extends StatelessWidget {
  final TextEditingController controller;
  const PasswordChecklist({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final p = value.text;
        return Padding(
          padding: const EdgeInsets.only(top: 10, left: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('A senha precisa ter:', style: AppTheme.body(12, color: AppColors.textPrimary)),
              const SizedBox(height: 4),
              ...PasswordRules.rules.map((r) {
                final ok = r.$2(p);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Icon(ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                          size: 15, color: ok ? AppColors.success : AppColors.textSecondary),
                      const SizedBox(width: 8),
                      Text(r.$1, style: AppTheme.body(12, color: ok ? AppColors.success : AppColors.textSecondary)),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}
