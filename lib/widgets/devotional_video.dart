import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'common.dart';

/// Vídeo curto em loop no topo do devocional. Ele só se move enquanto o áudio toca;
/// parado, mostra o primeiro quadro. Enquanto carrega (ou se falhar), mostra a imagem.
class DevotionalVideo extends StatefulWidget {
  /// Número do devocional (dia do ano), usado para escolher o vídeo.
  final int seed;
  final bool playing;
  final String? fallbackImage;
  const DevotionalVideo({super.key, required this.seed, required this.playing, this.fallbackImage});

  static const total = 10;

  @override
  State<DevotionalVideo> createState() => _DevotionalVideoState();
}

class _DevotionalVideoState extends State<DevotionalVideo> {
  VideoPlayerController? _c;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    final n = (widget.seed.abs() % DevotionalVideo.total) + 1;
    final name = 'assets/videos/v${n.toString().padLeft(2, '0')}.mp4';
    final c = VideoPlayerController.asset(name, videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
    _c = c;
    c.initialize().then((_) async {
      if (!mounted) return;
      await c.setVolume(0);
      await c.setLooping(true);
      if (widget.playing) await c.play();
      setState(() => _ready = true);
    }).catchError((_) {});
  }

  @override
  void didUpdateWidget(covariant DevotionalVideo old) {
    super.didUpdateWidget(old);
    final c = _c;
    if (c == null || !_ready || old.playing == widget.playing) return;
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
