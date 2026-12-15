/// Configuração do Supabase. A chave "anon" é pública por natureza:
/// o acesso aos dados é protegido pelas regras (RLS) no banco.
class AppConfig {
  static const supabaseUrl = 'https://zgahngozkdjpafmiukyw.supabase.co';
  static const supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InpnYWhuZ296a2RqcGFmbWl1a3l3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTE1MTE1MTIsImV4cCI6MjEwNzA4NzUxMn0.flQoe0J3ylpEzyILMLskriF5xcC4gsx3eBhzVhUoeRA';

  /// Link do grupo de WhatsApp da comunidade (plano gratuito).
  static const communityWhatsappUrl = '';
}
