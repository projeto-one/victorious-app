import 'package:flutter/material.dart';

import '../../data/repository.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'email_login_screen.dart';
import 'signup_screen.dart';

/// Tela de entrada: Google em destaque e, abaixo, a opção de e-mail e senha.
/// No iPhone aparece também o "Continuar com Apple".
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: AppLogo(size: 170)),
                  const SizedBox(height: 16),
                  Text('Fé e corrida, todos os dias.', textAlign: TextAlign.center, style: AppTheme.body(15)),
                  const SizedBox(height: 44),
                  if (Repo.appleDisponivel) ...[
                    AppleButton(loading: _appleLoading, onPressed: _apple),
                    const SizedBox(height: 12),
                  ],
                  GoogleButton(loading: _googleLoading, onPressed: _google),
                  const SizedBox(height: 20),
                  const OrDivider(),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const EmailLoginScreen())),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: BorderSide(color: AppColors.border, width: 1.4),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.mail_outline, size: 20),
                      label: Text('Entrar com e-mail e senha',
                          style: AppTheme.body(15, weight: FontWeight.w600, color: AppColors.textPrimary)),
                    ),
                  ),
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
                        onTap: () =>
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SignupScreen())),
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
    );
  }
}
