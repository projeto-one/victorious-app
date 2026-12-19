import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../data/app_data.dart';
import '../data/repository.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'auth/legal_screen.dart';
import 'crop_photo_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _uploading = false;

  Future<void> _changePhoto() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 90);
    if (picked == null || !mounted) return;
    final original = await picked.readAsBytes();
    if (!mounted) return;
    final bytes = await Navigator.push<Uint8List>(
      context,
      MaterialPageRoute(builder: (_) => CropPhotoScreen(image: original)),
    );
    if (bytes == null || !mounted) return;
    setState(() => _uploading = true);
    try {
      // PNG começa com 0x89 'P'; o resto tratamos como JPEG
      final ext = (bytes.length > 1 && bytes[0] == 0x89 && bytes[1] == 0x50) ? 'png' : 'jpeg';
      final url = await Repo.I.uploadAvatar(bytes, ext);
      AppData.I.setAvatar(url);
      if (mounted) showMessage(context, 'Foto atualizada!');
    } catch (e) {
      if (mounted) showMessage(context, 'Não foi possível enviar a foto. ${friendlyError(e)}', error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _chooseTheme() async {
    final current = ThemeController.I.value;
    final picked = await showModalBottomSheet<ThemeMode>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Tema do app', style: AppTheme.heading(18)),
              const SizedBox(height: 8),
              for (final (mode, icon, hint) in [
                (ThemeMode.system, Icons.brightness_auto_rounded, 'Segue o tema do celular'),
                (ThemeMode.light, Icons.light_mode_rounded, 'Fundo claro'),
                (ThemeMode.dark, Icons.dark_mode_rounded, 'Fundo escuro'),
              ])
                ListTile(
                  leading: Icon(icon, color: mode == current ? AppColors.primary : AppColors.textSecondary),
                  title: Text(ThemeController.label(mode), style: AppTheme.body(15, color: AppColors.textPrimary)),
                  subtitle: Text(hint, style: AppTheme.body(12)),
                  trailing: mode == current ? const Icon(Icons.check_rounded, color: AppColors.primary) : null,
                  onTap: () => Navigator.pop(ctx, mode),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) {
      await ThemeController.I.set(picked);
      if (mounted) setState(() {});
    }
  }

  Future<void> _editName() async {
    final c = TextEditingController(text: AppData.I.profile?.name ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Seu nome', style: AppTheme.heading(18)),
        content: TextField(controller: c, autofocus: true, style: TextStyle(color: AppColors.textPrimary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, c.text), child: const Text('Salvar')),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    try {
      await Repo.I.updateProfile(name: name);
      await AppData.I.refresh();
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    }
  }

  Future<void> _signOut() async {
    await Repo.I.signOut();
  }

  Future<void> _deleteAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Excluir conta?', style: AppTheme.heading(18)),
        content: Text(
          'Sua conta, sua foto, seus favoritos e seu histórico de devocionais serão apagados para sempre. '
          'Essa ação não pode ser desfeita.',
          style: AppTheme.body(14),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Repo.I.deleteAccount();
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppData.I,
      builder: (context, _) {
        final p = AppData.I.profile;
        final avatar = p?.avatarUrl ?? '';
        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              Text('Perfil', style: AppTheme.heading(26)),
              const SizedBox(height: 24),
              Center(
                child: GestureDetector(
                  onTap: _uploading ? null : _changePhoto,
                  child: Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.gradient),
                        child: CircleAvatar(
                          radius: 54,
                          backgroundColor: AppColors.surfaceAlt,
                          backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
                          child: _uploading
                              ? const CircularProgressIndicator()
                              : avatar.isEmpty
                                  ? Icon(Icons.person, size: 48, color: AppColors.textSecondary)
                                  : null,
                        ),
                      ),
                      Positioned(
                        right: 2,
                        bottom: 2,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primary,
                            border: Border.all(color: AppColors.background, width: 3),
                          ),
                          child: const Icon(Icons.camera_alt_rounded, size: 16, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: GestureDetector(
                  onTap: _editName,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(p?.name ?? '—', style: AppTheme.heading(22)),
                      const SizedBox(width: 6),
                      Icon(Icons.edit_rounded, size: 16, color: AppColors.textSecondary),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Center(child: Text(p?.email ?? '', style: AppTheme.body(14))),
              const SizedBox(height: 24),
              Row(
                children: [
                  _Stat(value: '${AppData.I.stats.streak}', label: 'Dias seguidos'),
                  const SizedBox(width: 12),
                  _Stat(value: '${AppData.I.completed.length}', label: 'Devocionais'),
                  const SizedBox(width: 12),
                  _Stat(value: '${AppData.I.favorites.length}', label: 'Favoritos'),
                ],
              ),
              const SizedBox(height: 28),
              CardBox(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _Item(
                      icon: Icons.dark_mode_outlined,
                      label: 'Tema: ${ThemeController.label(ThemeController.I.value)}',
                      onTap: _chooseTheme,
                    ),
                    const Divider(height: 1),
                    _Item(icon: Icons.info_outline_rounded, label: 'Sobre o app', onTap: () => _about(context)),
                    const Divider(height: 1),
                    _Item(
                      icon: Icons.privacy_tip_outlined,
                      label: 'Termos e privacidade',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LegalScreen())),
                    ),
                    const Divider(height: 1),
                    _Item(icon: Icons.logout_rounded, label: 'Sair da conta', onTap: _signOut),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _deleteAccount,
                child: Text('Excluir minha conta', style: AppTheme.body(13, color: AppColors.danger)),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _about(BuildContext context) async {
    var version = '';
    try {
      final info = await PackageInfo.fromPlatform();
      version = 'Versão ${info.version} (compilação ${info.buildNumber})';
    } catch (_) {}
    if (!context.mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('VICTORIOUS', style: AppTheme.heading(18)),
        content: Text(
          'Corpo, alma e espírito. O VICTORIOUS prepara o corredor antes de cada treino com devocionais '
          'bíblicos diários, para que a corrida também seja um ato de fé.\n\n$version\n'
          'Player em segundo plano: ${AppDiag.bgAudio}',
          style: AppTheme.body(14),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fechar'))],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) => Expanded(
        child: CardBox(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: AppTheme.heading(22)),
              const SizedBox(height: 2),
              Text(label, style: AppTheme.body(12)),
            ],
          ),
        ),
      );
}

class _Item extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Item({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: AppColors.textSecondary),
        title: Text(label, style: AppTheme.body(15, color: AppColors.textPrimary)),
        trailing: Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
        onTap: onTap,
      );
}
