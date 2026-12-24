import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../audio/audio_controller.dart';
import '../data/app_data.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/devotional_video.dart';

class DevotionalScreen extends StatefulWidget {
  final Devotional devotional;
  const DevotionalScreen({super.key, required this.devotional});
  @override
  State<DevotionalScreen> createState() => _DevotionalScreenState();
}

class _DevotionalScreenState extends State<DevotionalScreen> {
  final _audio = AudioController.I;
  bool _completing = false;
  bool _controls = true; // botão de play/pausa visível sobre o vídeo
  Timer? _hideTimer;

  Devotional get d => widget.devotional;

  @override
  void initState() {
    super.initState();
    // Se outro devocional estiver tocando, ele continua até a pessoa dar play neste.
    if (!_audio.playing || _audio.isCurrent(d)) _audio.load(d);
    if (_audio.isCurrent(d) && _audio.playing) _scheduleHide();
  }

  /// Enquanto toca, o botão some depois de alguns segundos; um toque no vídeo traz de volta.
  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted && _audio.isCurrent(d) && _audio.playing) setState(() => _controls = false);
    });
  }

  Future<void> _togglePlay(bool mine) async {
    if (!mine) await _audio.load(d);
    await _audio.toggle();
    if (!mounted) return;
    setState(() => _controls = true);
    if (_audio.playing) _scheduleHide();
  }

  void _onVideoTap(bool mine, bool playing, bool canPlay) {
    if (playing && !_controls) {
      setState(() => _controls = true);
      _scheduleHide();
    } else if (canPlay) {
      _togglePlay(mine);
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    AppData.I.refresh();
    super.dispose();
  }

  String _fmt(Duration x) =>
      '${x.inMinutes.remainder(60).toString().padLeft(2, '0')}:${x.inSeconds.remainder(60).toString().padLeft(2, '0')}';

  Future<void> _complete() async {
    setState(() => _completing = true);
    try {
      if (_audio.isCurrent(d)) await _audio.pause();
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
      listenable: Listenable.merge([AppData.I, _audio]),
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
                      if ((d.summary ?? '').isNotEmpty) ...[
                        const SizedBox(height: 20),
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
    final mine = _audio.isCurrent(d);
    final playing = mine && _audio.playing;
    final hasAudio = (d.audioUrl ?? '').isNotEmpty;
    final isReady = mine ? _audio.ready : true;
    final audioErr = mine && _audio.error;
    final pos = mine ? _audio.position : Duration.zero;
    final total = mine && _audio.duration.inMilliseconds > 0 ? _audio.duration : Duration(seconds: d.durationSeconds ?? 0);
    final frac = total.inMilliseconds > 0 ? (pos.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0) : 0.0;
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
                DevotionalVideo(seed: d.dayOfYear, playing: playing, fallbackImage: d.imageUrl),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _onVideoTap(mine, playing, hasAudio && isReady),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: (!playing || _controls) ? 1 : 0,
                    child: Container(color: Colors.black.withOpacity(0.15)),
                  ),
                ),
                // Título do devocional sobre o vídeo, no canto superior esquerdo
                IgnorePointer(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment(0.3, 0.6),
                        colors: [Color(0xB3000000), Color(0x00000000)],
                      ),
                    ),
                    alignment: Alignment.topLeft,
                    padding: const EdgeInsets.fromLTRB(18, 16, 60, 0),
                    child: Text(
                      d.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.heading(20, color: Colors.white).copyWith(
                        shadows: const [Shadow(color: Color(0x99000000), blurRadius: 8)],
                      ),
                    ),
                  ),
                ),
                Center(
                  child: IgnorePointer(
                    ignoring: playing && !_controls,
                    child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: (!playing || _controls) ? 1 : 0,
                    child: GestureDetector(
                    onTap: !hasAudio || !isReady ? null : () => _togglePlay(mine),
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
                          : audioErr
                              ? const Icon(Icons.error_outline, color: Colors.white)
                              : !isReady
                                  ? const Padding(
                                      padding: EdgeInsets.all(24),
                                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                                  : Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                      color: Colors.white, size: 40),
                    ),
                  ),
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
                    onChanged: mine && isReady
                        ? (v) => _audio.seek(Duration(milliseconds: (v * total.inMilliseconds).round()))
                        : null,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fmt(pos), style: AppTheme.body(12, color: AppColors.accent)),
                      if (audioErr)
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
