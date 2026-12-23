import 'package:flutter/material.dart';

import '../../data/repository.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'forgot_password_screen.dart';
import 'signup_screen.dart';

/// Entrar com e-mail e senha (aberta pelo botão da tela de entrada).
class EmailLoginScreen extends StatefulWidget {
  const EmailLoginScreen({super.key});
  @override
  State<EmailLoginScreen> createState() => _EmailLoginScreenState();
}

class _EmailLoginScreenState extends State<EmailLoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Repo.I.signIn(_email.text, _password.text);
      // o AuthGate mostra a Home; fecha esta tela
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, foregroundColor: AppColors.textPrimary),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _form,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: AppLogo(size: 120)),
                      const SizedBox(height: 28),
                      Text('Entrar com e-mail', textAlign: TextAlign.center, style: AppTheme.heading(22)),
                      const SizedBox(height: 20),
                      AppTextField(
                        controller: _email,
                        hint: 'E-mail',
                        icon: Icons.mail_outline,
                        keyboardType: TextInputType.emailAddress,
                        action: TextInputAction.next,
                        autofill: const [AutofillHints.email],
                        validator: (v) => (v == null || !v.contains('@')) ? 'Digite um e-mail válido' : null,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: _password,
                        hint: 'Senha',
                        icon: Icons.lock_outline,
                        obscure: true,
                        action: TextInputAction.done,
                        autofill: const [AutofillHints.password],
                        validator: (v) => (v == null || v.isEmpty) ? 'Digite sua senha' : null,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => Navigator.of(context)
                              .push(MaterialPageRoute(builder: (_) => ForgotPasswordScreen(email: _email.text))),
                          child: Text('Esqueceu sua senha?', style: AppTheme.body(12, color: AppColors.textPrimary)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      GradientButton(label: 'Entrar', loading: _loading, onPressed: _submit),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Text(_error!, textAlign: TextAlign.center, style: AppTheme.body(13, color: AppColors.danger)),
                      ],
                      const SizedBox(height: 36),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Não tem conta? ', style: AppTheme.body(14)),
                          GestureDetector(
                            onTap: () => Navigator.of(context)
                                .push(MaterialPageRoute(builder: (_) => const SignupScreen())),
                            child: Text('Crie agora',
                                style: AppTheme.body(14, color: AppColors.accent, weight: FontWeight.w700)),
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
      ),
    );
  }
}
