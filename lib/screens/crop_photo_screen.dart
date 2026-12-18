import 'dart:typed_data';

import 'package:crop_your_image/crop_your_image.dart';
import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/common.dart';

/// Tela para enquadrar a foto de perfil num círculo (arrastar e dar zoom).
/// Devolve os bytes da imagem recortada, ou null se a pessoa cancelar.
class CropPhotoScreen extends StatefulWidget {
  final Uint8List image;
  const CropPhotoScreen({super.key, required this.image});

  @override
  State<CropPhotoScreen> createState() => _CropPhotoScreenState();
}

class _CropPhotoScreenState extends State<CropPhotoScreen> {
  final _controller = CropController();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text('Ajustar foto', style: AppTheme.heading(18, color: Colors.white)),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Crop(
                image: widget.image,
                controller: _controller,
                aspectRatio: 1,
                withCircleUi: true,
                interactive: true,
                baseColor: Colors.black,
                maskColor: Colors.black.withValues(alpha: 0.6),
                onCropped: (bytes) {
                  if (mounted) Navigator.pop(context, bytes);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: Column(
                children: [
                  Text('Arraste e use dois dedos para aproximar',
                      style: AppTheme.body(13, color: AppColors.textSecondary)),
                  const SizedBox(height: 16),
                  GradientButton(
                    label: 'Usar esta foto',
                    loading: _busy,
                    onPressed: () {
                      setState(() => _busy = true);
                      _controller.crop();
                    },
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Cancelar', style: AppTheme.body(14, color: AppColors.textSecondary)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
