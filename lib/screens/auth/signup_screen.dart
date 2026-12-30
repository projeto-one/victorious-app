import 'package:flutter/material.dart';

import '../../data/repository.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/password_rules.dart';
import 'legal_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _terms = false;
  bool _loading = false;
  String? _error;
  bool _googleLoading = false;
  bool _appleLoading = false;

  Future<void> _apple() async {
    setState(() {
      _appleLoading = true;
      _error = null;
    });
    try {
      await Repo.I.signInWithApple();
      if (mounted && Repo.I.uid != null) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _appleLoading = false);
    }
  }

  Future<void> _google() async {
    setState(() {
      _googleLoading = true;
      _error = null;
    });
    try {
      await Repo.I.signInWithGoogle();
    } catch (e) {
      setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
      final loggedIn = await Repo.I.signUp(
        name: _name.text,
        email: _email.text,
        phone: digits.isEmpty ? '' : '+55$digits',
        password: _password.text,
      );
      if (!mounted) return;
      if (loggedIn) {
        Navigator.of(context).popUntil((r) => r.isFirst); // o AuthGate mostra a Home
      } else {
        await showDialog(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: Text('Confirme seu e-mail', style: AppTheme.heading(18)),
            content: Text(
              'Enviamos um link para ${_email.text.trim()}. Abra o e-mail, confirme e depois entre com sua senha.',
              style: AppTheme.body(14),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Entendi'))],
          ),
        );
        if (mounted) Navigator.of(context).pop();
      }
    } catch (e) {
      setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: AppLogo(size: 110)),
                    const SizedBox(height: 16),
                    Text('Crie sua conta', textAlign: TextAlign.center, style: AppTheme.heading(24)),
                    const SizedBox(height: 6),
                    Text('Prepare corpo, alma e espírito antes de cada corrida.',
                        textAlign: TextAlign.center, style: AppTheme.body(14)),
                    const SizedBox(height: 28),
                    AppTextField(
                      controller: _name,
                      hint: 'Nome',
                      icon: Icons.person_outline,
                      action: TextInputAction.next,
                      validator: (v) => (v == null || v.trim().length < 2) ? 'Digite seu nome' : null,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _email,
                      hint: 'E-mail',
                      icon: Icons.mail_outline,
                      keyboardType: TextInputType.emailAddress,
                      action: TextInputAction.next,
                      validator: (v) => (v == null || !v.contains('@') || !v.contains('.')) ? 'Digite um e-mail válido' : null,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _phone,
                      hint: '(21) 99999-9999',
                      icon: Icons.phone_outlined,
                      prefix: Text('🇧🇷 +55', style: AppTheme.body(15, color: AppColors.textPrimary)),
                      keyboardType: TextInputType.phone,
                      action: TextInputAction.next,
                      validator: (v) {
                        final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
                        return (d.length < 10 || d.length > 11) ? 'Digite o celular com DDD' : null;
                      },
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _password,
                      hint: 'Senha',
                      icon: Icons.lock_outline,
                      obscure: true,
                      action: TextInputAction.next,
                      validator: PasswordRules.validate,
                    ),
                    PasswordChecklist(controller: _password),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _confirm,
                      hint: 'Confirme a senha',
                      icon: Icons.lock_outline,
                      obscure: true,
                      action: TextInputAction.done,
                      validator: (v) => v != _password.text ? 'As senhas não conferem' : null,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Checkbox(
                          value: _terms,
                          onChanged: (v) => setState(() => _terms = v ?? false),
                          activeColor: AppColors.primary,
                          side: BorderSide(color: AppColors.textSecondary),
                        ),
                        Expanded(
                          child: Wrap(
                            children: [
                              Text('Li e aceito os ', style: AppTheme.body(13)),
                              GestureDetector(
                                onTap: () => Navigator.of(context)
                                    .push(MaterialPageRoute(builder: (_) => const LegalScreen())),
                                child: Text('Termos de Uso e a Política de Privacidade',
                                    style: AppTheme.body(13, color: AppColors.accent, weight: FontWeight.w600)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // só fica clicável com os termos aceitos
                    GradientButton(label: 'Cadastrar', loading: _loading, onPressed: _terms ? _submit : null),
                    const SizedBox(height: 20),
                    const OrDivider(),
                    const SizedBox(height: 20),
                    if (Repo.appleDisponivel) ...[
                      AppleButton(
                          label: 'Cadastrar com Apple', loading: _appleLoading, onPressed: _terms ? _apple : null),
                      const SizedBox(height: 12),
                    ],
                    GoogleButton(
                        label: 'Cadastrar com Google',
                        loading: _googleLoading,
                        onPressed: _terms ? _google : null),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(_error!, textAlign: TextAlign.center, style: AppTheme.body(13, color: AppColors.danger)),
                    ],
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Já tem conta? ', style: AppTheme.body(14)),
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: Text('Entrar', style: AppTheme.body(14, color: AppColors.accent, weight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
