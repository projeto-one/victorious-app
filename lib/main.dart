import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'audio/audio_controller.dart';
import 'config.dart';
import 'screens/auth/login_screen.dart';
import 'screens/main_shell.dart';
import 'screens/splash_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeController.I.load();
  // Player na tela de bloqueio e na central de notificações.
  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.victorious.app.audio',
      androidNotificationChannelName: 'Devocional',
      androidNotificationOngoing: true,
      androidNotificationIcon: 'drawable/ic_stat_victorious',
    );
    AppDiag.bgAudio = 'ativo';
  } catch (e) {
    AppDiag.bgAudio = 'erro: $e';
  }
  // iPhone: sem isto o iOS trata o app como "som ambiente", que para ao bloquear a tela
  // e não mostra o player na tela de bloqueio.
  try {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.speech());
  } catch (_) {}
  await Supabase.initialize(url: AppConfig.supabaseUrl, anonKey: AppConfig.supabaseAnonKey);
  runApp(const VictoriousApp());
}

class VictoriousApp extends StatelessWidget {
  const VictoriousApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.I,
      builder: (context, mode, _) => MaterialApp(
        title: 'Victorious',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        builder: (context, child) {
          final dark = Theme.of(context).brightness == Brightness.dark;
          if (dark != AppColors.isDark) {
            AppColors.isDark = dark;
            // redesenha todas as telas com as cores novas, sem perder onde a pessoa está
            WidgetsBinding.instance.addPostFrameCallback((_) => WidgetsBinding.instance.reassembleApplication());
          }
          SystemChrome.setSystemUIOverlayStyle(dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark);
          return child ?? const SizedBox.shrink();
        },
        home: const AuthGate(),
      ),
    );
  }
}

/// Mostra a splash por ~2s e depois vai para Login ou para o app,
/// conforme a pessoa já esteja logada. Reage a login/logout.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _splashDone = false;
  late final StreamSubscription<AuthState> _sub;

  @override
  void initState() {
    super.initState();
    _sub = Supabase.instance.client.auth.onAuthStateChange.listen((_) {
      if (Supabase.instance.client.auth.currentSession == null && AudioController.I.current != null) {
        AudioController.I.stop();
      }
      if (mounted) setState(() {});
    });
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _splashDone = true);
    });
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;
    final Widget child;
    if (!_splashDone) {
      child = const SplashScreen();
    } else if (session == null) {
      child = const LoginScreen();
    } else {
      child = MainShell(key: ValueKey(session.user.id));
    }
    return AnimatedSwitcher(duration: const Duration(milliseconds: 450), child: child);
  }
}
