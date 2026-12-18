import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

import '../data/app_data.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../theme.dart';
import '../widgets/common.dart';

class DevotionalScreen extends StatefulWidget {
  final Devotional devotional;
  const DevotionalScreen({super.key, required this.devotional});
  @override
  State<DevotionalScreen> createState() => _DevotionalScreenState();
}

class _DevotionalScreenState extends State<DevotionalScreen> {
  final _player = AudioPlayer();
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _ready = false;
  bool _audioError = false;
  bool _completing = false;
  int _lastSaved = 0;
  final List<StreamSubscription> _subs = [];

  Devotional get d => widget.devotional;

  @override
  void initState() {
    super.initState();
    _setupAudio();
  }

  Future<void> _setupAudio() async {
    final url = d.audioUrl;
    if (url == null || url.isEmpty) return;
    try {
      final img = d.imageUrl;
      final dur = await _player.setAudioSource(AudioSource.uri(
        Uri.parse(url),
        tag: MediaItem(
          id: d.id,
          title: d.title,
          artist: 'VICTORIOUS',
          album: d.verseRef ?? 'Devocional',
          artUri: (img != null && img.isNotEmpty) ? Uri.parse(img) : null,
        ),
      ));
      final saved = await Repo.I.positionFor(d.id);
      if (saved > 5 && (dur == null || saved < dur.inSeconds - 5)) {
        await _player.seek(Duration(seconds: saved));
      }
      _subs.add(_player.positionStream.listen((p) {
        if (!mounted) return;
        setState(() => _position = p);
        if ((p.inSeconds - _lastSaved).abs() >= 10) {
          _lastSaved = p.inSeconds;
          Repo.I.savePosition(d.id, p.inSeconds).catchError((_) {});
        }
      }));
      _subs.add(_player.durationStream.listen((x) {
        if (mounted && x != null) setState(() => _duration = x);
      }));
      _subs.add(_player.playerStateStream.listen((s) {
        if (!mounted) return;
        if (s.processingState == ProcessingState.completed) {
          _player.pause();
          _player.seek(Duration.zero);
        }
        setState(() {});
      }));
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      if (mounted) setState(() => _audioError = true);
    }
  }

  @override
  void dispose() {
    final pos = _player.position.inSeconds;
    if (pos > 0) Repo.I.savePosition(d.id, pos).catchError((_) {});
    for (final s in _subs) {
      s.cancel();
    }
    _player.dispose();
    AppData.I.refresh();
    super.dispose();
  }

  static bool _askedNotification = false;

  /// No Android 13+, o player da tela de bloqueio precisa da permissão de notificações.
  Future<void> _play() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android && !_askedNotification) {
      _askedNotification = true;
      try {
        final st = await Permission.notification.status;
        if (!st.isGranted && !st.isPermanentlyDenied) await Permission.notification.request();
      } catch (_) {}
    }
    await _player.play();
  }

  String _fmt(Duration x) =>
      '${x.inMinutes.remainder(60).toString().padLeft(2, '0')}:${x.inSeconds.remainder(60).toString().padLeft(2, '0')}';

  Future<void> _complete() async {
    setState(() => _completing = true);
    try {
      await _player.pause();
      await AppData.I.markCompleted(d.id);
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('💪', style: TextStyle(fontSize: 44)),
                const SizedBox(height: 10),
                Text('Devocional concluído!', style: AppTheme.heading(20)),
                const SizedBox(height: 6),
                Text(
                  AppData.I.stats.streak > 1
                      ? '${AppData.I.stats.streak} dias seguidos. Agora é com você: bom treino!'
                      : 'Espírito alimentado. Agora é com você: bom treino!',
                  textAlign: TextAlign.center,
                  style: AppTheme.body(14),
                ),
                const SizedBox(height: 20),
                GradientButton(label: 'Bora treinar', onPressed: () => Navigator.of(context).pop()),
              ],
            ),
          ),
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _completing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppData.I,
      builder: (context, _) {
        final fav = AppData.I.favorites.contains(d.id);
        final done = AppData.I.completed.contains(d.id);
        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                // topo
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Row(
                    children: [
                      _RoundButton(icon: Icons.chevron_left_rounded, onTap: () => Navigator.of(context).pop()),
                      Expanded(
                        child: Text('Dia ${d.dayOfYear} de 365',
                            textAlign: TextAlign.center, style: AppTheme.heading(17)),
                      ),
                      _RoundButton(
                        icon: fav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                        color: fav ? AppColors.accent : AppColors.textPrimary,
                        onTap: () => AppData.I.toggleFavorite(d.id).catchError((e) {
                          showMessage(context, friendlyError(e), error: true);
                        }),
                      ),
                      const SizedBox(width: 8),
                      _RoundButton(
                        icon: Icons.share_outlined,
                        onTap: () => Share.share(
                          '${d.title}\n\n"${d.verseText ?? ''}" ${d.verseRef ?? ''}\n\nOuça o devocional de hoje no app VICTORIOUS.',
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: [
                      _player_(),
                      const SizedBox(height: 24),
                      Text(d.title, style: AppTheme.heading(24)),
                      if ((d.summary ?? '').isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(d.summary!, style: AppTheme.body(15)),
                      ],
                      if ((d.verseText ?? '').isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: const Border(left: BorderSide(color: AppColors.primary, width: 3)),
                          ),
                          child: Text.rich(
                            TextSpan(children: [
                              TextSpan(text: '"${d.verseText}"'),
                              if ((d.verseRef ?? '').isNotEmpty)
                                TextSpan(
                                  text: ' — ${d.verseRef}',
                                  style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700),
                                ),
                            ]),
                            style: AppTheme.body(15, color: AppColors.textPrimary),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  decoration: BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
                  child: done
                      ? Container(
                          height: 52,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(color: AppColors.success.withOpacity(0.6)),
                          ),
                          child: Text('✓ Concluído. Bom treino!',
                              style: AppTheme.heading(15, color: AppColors.success)),
                        )
                      : GradientButton(label: 'Concluir e ir treinar 💪', loading: _completing, onPressed: _complete),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _player_() {
    final playing = _player.playing;
    final hasAudio = (d.audioUrl ?? '').isNotEmpty;
    final total = _duration.inMilliseconds > 0 ? _duration : Duration(seconds: d.durationSeconds ?? 0);
    final frac = total.inMilliseconds > 0 ? (_position.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0) : 0.0;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        color: AppColors.surface,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: 210,
            child: Stack(
              fit: StackFit.expand,
              children: [
                NetImage(d.imageUrl),
                Container(color: Colors.black.withOpacity(0.15)),
                Center(
                  child: GestureDetector(
                    onTap: !hasAudio || !_ready
                        ? null
                        : () => playing ? _player.pause() : _play(),
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.gradient,
                        boxShadow: [BoxShadow(color: AppColors.purple.withOpacity(0.5), blurRadius: 24)],
                      ),
                      child: !hasAudio
                          ? const Icon(Icons.headset_off_rounded, color: Colors.white)
                          : _audioError
                              ? const Icon(Icons.error_outline, color: Colors.white)
                              : !_ready
                                  ? const Padding(
                                      padding: EdgeInsets.all(24),
                                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                                  : Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                      color: Colors.white, size: 40),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
            child: Column(
              children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    activeTrackColor: AppColors.violet,
                    inactiveTrackColor: AppColors.border,
                    thumbColor: Colors.white,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape: SliderComponentShape.noOverlay,
                  ),
                  child: Slider(
                    value: frac,
                    onChanged: _ready
                        ? (v) => _player.seek(Duration(milliseconds: (v * total.inMilliseconds).round()))
                        : null,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fmt(_position), style: AppTheme.body(12, color: AppColors.accent)),
                      if (_audioError)
                        Text('Não foi possível carregar o áudio', style: AppTheme.body(11, color: AppColors.danger))
                      else if (!hasAudio)
                        Text('Devocional sem áudio', style: AppTheme.body(11)),
                      Text(_fmt(total), style: AppTheme.body(12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;
  const _RoundButton({required this.icon, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) => InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surface,
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(icon, color: color ?? AppColors.textPrimary, size: 22),
        ),
      );
}
