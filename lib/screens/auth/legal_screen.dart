import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme.dart';

/// Resumo dos termos e da privacidade, com links para os textos completos no site.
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
            'Coletamos seu nome, e-mail, celular (se informado), foto de perfil (se enviada) e o registro '
            'dos devocionais que você ouviu, concluiu e favoritou. Usamos esses dados para o funcionamento '
            'do app e para falar com você sobre o VICTORIOUS. Não coletamos sua localização, não usamos '
            'anúncios nem rastreamento e não vendemos seus dados. Você pode excluir sua conta e seus dados '
            'a qualquer momento em Perfil > Excluir conta.',
            style: AppTheme.body(14),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => launchUrl(Uri.parse('https://admin.victorious.com.br/privacidade.html'),
                mode: LaunchMode.externalApplication),
            child: Text('Ler a política de privacidade completa',
                style: AppTheme.body(14, color: AppColors.accent, weight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () => launchUrl(Uri.parse('https://admin.victorious.com.br/termos.html'),
                mode: LaunchMode.externalApplication),
            child: Text('Ler os termos de uso completos',
                style: AppTheme.body(14, color: AppColors.accent, weight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
