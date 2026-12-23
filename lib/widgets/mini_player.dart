import 'package:flutter/material.dart';

import '../audio/audio_controller.dart';
import '../screens/devotional_screen.dart';
import '../theme.dart';
import 'common.dart';

/// Barrinha acima da navegação: mostra o devocional que está tocando.
/// Tocar nela abre o devocional; o X para o áudio e esconde a barra.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final audio = AudioController.I;
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final d = audio.current;
        if (d == null || !audio.showMini) return const SizedBox.shrink();
        final total = audio.duration.inMilliseconds;
        final frac = total > 0 ? (audio.position.inMilliseconds / total).clamp(0.0, 1.0) : 0.0;
        return Material(
          color: AppColors.surface,
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => DevotionalScreen(devotional: d)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(
                  value: frac,
                  minHeight: 2,
                  backgroundColor: AppColors.border,
                  valueColor: const AlwaysStoppedAnimation(AppColors.violet),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(width: 44, height: 44, child: NetImage(d.imageUrl)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(d.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.heading(14, weight: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text(d.verseRef ?? 'Dia ${d.dayOfYear} de 365',
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.body(12)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: audio.playing ? 'Pausar' : 'Tocar',
                        onPressed: audio.toggle,
                        icon: Icon(audio.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            color: AppColors.textPrimary, size: 32),
                      ),
                      IconButton(
                        tooltip: 'Fechar',
                        onPressed: audio.stop,
                        icon: Icon(Icons.close_rounded, color: AppColors.textSecondary, size: 22),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
