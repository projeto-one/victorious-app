import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'common.dart';

/// Vídeo curto em loop no topo do devocional. Ele só se move enquanto o áudio toca;
/// antes do primeiro play (ou se falhar) mostra a imagem do devocional.
class DevotionalVideo extends StatefulWidget {
  /// Número do devocional (dia do ano), usado para escolher o vídeo.
  final int seed;
  final bool playing;
  final String? fallbackImage;
  const DevotionalVideo({super.key, required this.seed, required this.playing, this.fallbackImage});

  static const total = 6;

  @override
  State<DevotionalVideo> createState() => _DevotionalVideoState();
}

class _DevotionalVideoState extends State<DevotionalVideo> {
  VideoPlayerController? _c;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    if (widget.playing) _start();
  }

  /// Prepara o vídeo só depois que o áudio já começou, para não atrasar o play.
  Future<void> _start() async {
    if (_c != null) return;
    final n = (widget.seed.abs() % DevotionalVideo.total) + 1;
    final name = 'assets/videos/v${n.toString().padLeft(2, '0')}.mp4';
    // No iPhone, "misturar com outros sons" faz o sistema esconder o player da tela de bloqueio.
    final ios = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final c = VideoPlayerController.asset(name, videoPlayerOptions: VideoPlayerOptions(mixWithOthers: !ios));
    _c = c;
    await Future.delayed(const Duration(milliseconds: 400));
    try {
      await c.initialize();
      if (!mounted) return;
      await c.setVolume(0);
      // O vídeo mexe na configuração de áudio do iPhone: devolve a do devocional.
      if (ios) {
        try {
          await (await AudioSession.instance).configure(const AudioSessionConfiguration.speech());
        } catch (_) {}
      }
      await c.setLooping(true);
      if (widget.playing) await c.play();
      setState(() => _ready = true);
    } catch (_) {}
  }

  @override
  void didUpdateWidget(covariant DevotionalVideo old) {
    super.didUpdateWidget(old);
    if (old.playing == widget.playing) return;
    final c = _c;
    if (c == null) {
      if (widget.playing) _start();
      return;
    }
    if (!_ready) return;
    widget.playing ? c.play() : c.pause();
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Stack(
      fit: StackFit.expand,
      children: [
        NetImage(widget.fallbackImage),
        if (c != null && _ready)
          FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: c.value.size.width,
              height: c.value.size.height,
              child: VideoPlayer(c),
            ),
          ),
      ],
    );
  }
}
