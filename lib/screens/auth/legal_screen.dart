import 'package:flutter/material.dart';

import '../../theme.dart';

/// Texto provisório. Precisa ser revisado pelos sócios antes da publicação.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text('Termos e Privacidade', style: AppTheme.heading(18)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Termos de Uso', style: AppTheme.heading(20)),
          const SizedBox(height: 8),
          Text(
            'O VICTORIOUS oferece devocionais cristãos para corredores. O conteúdo tem finalidade '
            'espiritual e motivacional e não substitui orientação médica ou de educação física. '
            'Ao criar uma conta, você se compromete a usar o app de forma pessoal e respeitosa.',
            style: AppTheme.body(14),
          ),
          const SizedBox(height: 24),
          Text('Política de Privacidade', style: AppTheme.heading(20)),
          const SizedBox(height: 8),
          Text(
            'Coletamos nome, e-mail, celular e, se você quiser, uma foto de perfil, além do registro '
            'dos devocionais que você concluiu e favoritou. Usamos esses dados apenas para o funcionamento '
            'do app e para falar com você sobre o VICTORIOUS. Não vendemos seus dados. Você pode excluir '
            'sua conta e todos os seus dados a qualquer momento em Perfil > Excluir conta.',
            style: AppTheme.body(14),
          ),
        ],
      ),
    );
  }
}
