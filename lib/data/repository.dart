import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import 'models.dart';

/// Todo o acesso ao Supabase fica aqui.
class Repo {
  Repo._();
  static final Repo I = Repo._();

  SupabaseClient get _db => Supabase.instance.client;
  String? get uid => _db.auth.currentUser?.id;

  // ---------- Auth ----------
  /// Endereço para onde o Google devolve a pessoa no celular (abre o app).
  static const mobileRedirect = 'com.victorious.app://login-callback';

  /// Login com Google: abre a tela do Google e volta logado.
  Future<void> signInWithGoogle() async {
    await _db.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? '${AppConfig.webBaseUrl}/' : mobileRedirect,
      authScreenLaunchMode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
      queryParams: const {'prompt': 'select_account'},
    );
  }

  /// "Entrar com Apple" só aparece no iPhone (é exigência da Apple quando há login com Google).
  static bool get appleDisponivel => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Login com Apple nativo do iPhone: a Apple devolve um token que o Supabase valida.
  /// Retorna false se a pessoa cancelou.
  Future<bool> signInWithApple() async {
    final rawNonce = List.generate(32, (_) => Random.secure().nextInt(256)).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final hashed = sha256.convert(utf8.encode(rawNonce)).toString();
    final AuthorizationCredentialAppleID cred;
    try {
      cred = await SignInWithApple.getAppleIDCredential(
        scopes: [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
        nonce: hashed,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return false;
      rethrow;
    }
    final token = cred.identityToken;
    if (token == null) throw AuthException('A Apple não devolveu o login. Tente de novo.');
    await _db.auth.signInWithIdToken(provider: OAuthProvider.apple, idToken: token, nonce: rawNonce);
    // A Apple só envia o nome na primeira vez: guarda no perfil se ele ainda estiver vazio.
    final nome = [cred.givenName, cred.familyName].where((p) => (p ?? '').trim().isNotEmpty).join(' ').trim();
    if (nome.isNotEmpty) {
      try {
        final p = await _db.from('profiles').select('name').eq('id', uid!).maybeSingle();
        if ((p?['name'] as String? ?? '').trim().isEmpty) await updateProfile(name: nome);
      } catch (_) {}
    }
    return true;
  }

  Future<void> signIn(String email, String password) async {
    await _db.auth.signInWithPassword(email: email.trim(), password: password);
  }

  /// Nome e telefone vão nos metadados; o banco cria o perfil sozinho (trigger).
  Future<bool> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final res = await _db.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'name': name.trim(), 'phone': phone.trim()},
      emailRedirectTo: AppConfig.emailConfirmedUrl,
    );
    // Se o projeto exige confirmação de e-mail, não vem sessão.
    return res.session != null;
  }

  Future<void> resetPassword(String email) =>
      _db.auth.resetPasswordForEmail(email.trim(), redirectTo: AppConfig.resetPasswordUrl);

  Future<void> signOut() => _db.auth.signOut();

  Future<void> deleteAccount() async {
    // Apaga também a foto de perfil (os arquivos não somem junto com a conta).
    final id = uid;
    if (id != null) {
      try {
        await _db.storage
            .from('avatars')
            .remove(['$id/avatar.png', '$id/avatar.jpeg', '$id/avatar.jpg']);
      } catch (_) {}
    }
    await _db.rpc('delete_my_account');
    try {
      await _db.auth.signOut();
    } catch (_) {}
  }

  // ---------- Perfil ----------
  Future<Profile?> myProfile() async {
    if (uid == null) return null;
    final row = await _db.from('profiles').select().eq('id', uid!).maybeSingle();
    return row == null ? null : Profile.fromMap(row);
  }

  Future<void> touchLastSeen() async {
    try {
      await _db.rpc('touch_last_seen');
    } catch (_) {}
  }

  Future<void> updateProfile({String? name, String? phone}) async {
    await _db.from('profiles').update({
      if (name != null) 'name': name.trim(),
      if (phone != null) 'phone': phone.trim(),
    }).eq('id', uid!);
  }

  Future<String> uploadAvatar(Uint8List bytes, String extension) async {
    final path = '$uid/avatar.$extension';
    final storage = _db.storage.from('avatars');
    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(upsert: true, contentType: 'image/$extension'),
    );
    // carimbo de tempo evita que o app mostre a foto antiga em cache
    final url = '${storage.getPublicUrl(path)}?v=${DateTime.now().millisecondsSinceEpoch}';
    await _db.from('profiles').update({'avatar_url': url}).eq('id', uid!);
    return url;
  }

  // ---------- Devocionais ----------
  /// Data de hoje no horário de Brasília (UTC-3), no formato do banco (AAAA-MM-DD).
  static String _hojeBrasilia() =>
      DateTime.now().toUtc().subtract(const Duration(hours: 3)).toIso8601String().substring(0, 10);

  Future<Devotional?> todaysDevotional() async {
    // Só publicados com data <= hoje (o filtro também vale para contas de administrador,
    // que pelo banco enxergariam rascunhos e arquivados). O mais recente é o "do dia".
    final row = await _db
        .from('devotionals')
        .select()
        .eq('status', 'published')
        .lte('publish_date', _hojeBrasilia())
        .order('publish_date', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : Devotional.fromMap(row);
  }

  Future<List<Devotional>> allDevotionals() async {
    final rows = await _db
        .from('devotionals')
        .select()
        .eq('status', 'published')
        .lte('publish_date', _hojeBrasilia())
        .order('publish_date', ascending: false);
    return rows.map<Devotional>((r) => Devotional.fromMap(r)).toList();
  }

  Future<Devotional?> devotional(String id) async {
    final row = await _db.from('devotionals').select().eq('id', id).maybeSingle();
    return row == null ? null : Devotional.fromMap(row);
  }

  // ---------- Conclusão / estatísticas ----------
  Future<UserStats> myStats() async {
    try {
      final res = await _db.rpc('my_stats');
      return UserStats.fromMap(Map<String, dynamic>.from(res as Map));
    } catch (_) {
      return UserStats.empty();
    }
  }

  Future<Set<String>> completedIds() async {
    final rows = await _db.from('devotional_completions').select('devotional_id').eq('user_id', uid!);
    return rows.map<String>((r) => r['devotional_id'] as String).toSet();
  }

  Future<void> complete(String devotionalId) async {
    await _db.from('devotional_completions').upsert(
      {'user_id': uid, 'devotional_id': devotionalId},
      onConflict: 'user_id,devotional_id',
      ignoreDuplicates: true,
    );
  }

  // ---------- Favoritos ----------
  Future<Set<String>> favoriteIds() async {
    final rows = await _db.from('favorites').select('devotional_id').eq('user_id', uid!);
    return rows.map<String>((r) => r['devotional_id'] as String).toSet();
  }

  Future<List<Devotional>> favorites() async {
    final rows = await _db
        .from('favorites')
        .select('created_at, devotionals(*)')
        .eq('user_id', uid!)
        .order('created_at', ascending: false);
    return rows
        .where((r) => r['devotionals'] != null && r['devotionals']['status'] == 'published')
        .map<Devotional>((r) => Devotional.fromMap(Map<String, dynamic>.from(r['devotionals'])))
        .toList();
  }

  Future<void> setFavorite(String devotionalId, bool value) async {
    if (value) {
      await _db.from('favorites').upsert(
        {'user_id': uid, 'devotional_id': devotionalId},
        onConflict: 'user_id,devotional_id',
        ignoreDuplicates: true,
      );
    } else {
      await _db.from('favorites').delete().eq('user_id', uid!).eq('devotional_id', devotionalId);
    }
  }

  // ---------- Progresso do áudio ----------
  Future<int> positionFor(String devotionalId) async {
    final row = await _db
        .from('listening_progress')
        .select('position_seconds')
        .eq('user_id', uid!)
        .eq('devotional_id', devotionalId)
        .maybeSingle();
    return (row?['position_seconds'] ?? 0) as int;
  }

  Future<void> savePosition(String devotionalId, int seconds) async {
    await _db.from('listening_progress').upsert({
      'user_id': uid,
      'devotional_id': devotionalId,
      'position_seconds': seconds,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id,devotional_id');
  }

  /// Último devocional começado e ainda não concluído.
  Future<InProgress?> continueListening() async {
    final done = await completedIds();
    final rows = await _db
        .from('listening_progress')
        .select('position_seconds, devotionals(*)')
        .eq('user_id', uid!)
        .gt('position_seconds', 5)
        .order('updated_at', ascending: false)
        .limit(10);
    for (final r in rows) {
      final d = r['devotionals'];
      if (d == null || d['status'] != 'published') continue;
      final dev = Devotional.fromMap(Map<String, dynamic>.from(d));
      if (done.contains(dev.id)) continue;
      return InProgress(dev, r['position_seconds'] as int);
    }
    return null;
  }
}

/// Traduz os erros mais comuns do Supabase para português.
String friendlyError(Object e) {
  final msg = e is AuthException ? e.message : e.toString();
  final m = msg.toLowerCase();
  if (m.contains('invalid login credentials')) return 'E-mail ou senha incorretos.';
  if (m.contains('email not confirmed')) return 'Confirme seu e-mail pelo link que enviamos antes de entrar.';
  if (m.contains('already registered') || m.contains('already exists')) return 'Este e-mail já tem cadastro. Tente entrar.';
  if (m.contains('password should be at least')) return 'A senha precisa ter pelo menos 6 caracteres.';
  if (m.contains('password should contain') || m.contains('weak password') || m.contains('weak_password')) {
    return 'Senha fraca: use letra maiúscula, letra minúscula, número e caractere especial.';
  }
  if (m.contains('same password') || m.contains('should be different')) return 'A nova senha precisa ser diferente da atual.';
  if (m.contains('rate limit') || m.contains('too many')) return 'Muitas tentativas. Aguarde um pouco e tente de novo.';
  if (m.contains('network') || m.contains('socket') || m.contains('failed host lookup') || m.contains('clientexception')) {
    return 'Sem conexão com a internet.';
  }
  if (m.contains('invalid email') || m.contains('unable to validate email')) return 'E-mail inválido.';
  return 'Algo deu errado. Tente de novo.';
}
