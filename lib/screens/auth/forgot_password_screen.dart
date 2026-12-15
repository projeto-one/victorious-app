import 'package:flutter/material.dart';

import '../../data/repository.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String email;
  const ForgotPasswordScreen({super.key, this.email = ''});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.email);
  final _form = GlobalKey<FormState>();
  bool _loading = false;
  bool _sent = false;

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await Repo.I.resetPassword(_email.text);
      setState(() => _sent = true);
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Recuperar senha', style: AppTheme.heading(26)),
                const SizedBox(height: 8),
                Text(
                  _sent
                      ? 'Pronto! Se existir uma conta com esse e-mail, você vai receber um link para criar uma nova senha.'
                      : 'Digite o e-mail da sua conta e enviaremos um link para você criar uma nova senha.',
                  style: AppTheme.body(14),
                ),
                const SizedBox(height: 28),
                if (!_sent) ...[
                  AppTextField(
                    controller: _email,
                    hint: 'E-mail',
                    icon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) => (v == null || !v.contains('@')) ? 'Digite um e-mail válido' : null,
                  ),
                  const SizedBox(height: 20),
                  GradientButton(label: 'Enviar link', loading: _loading, onPressed: _send),
                ] else
                  GradientButton(label: 'Voltar para o login', onPressed: () => Navigator.of(context).pop()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
