import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/app_data.dart';
import '../data/repository.dart';
import '../theme.dart';
import '../widgets/mini_player.dart';
import 'devotionals_list_screen.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

/// Estrutura com a barra de navegação de baixo (4 abas na V1).
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  static void goToTab(BuildContext context, int index) =>
      context.findAncestorStateOfType<_MainShellState>()?.setTab(index);

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void setTab(int i) => setState(() => _index = i);

  @override
  void initState() {
    super.initState();
    AppData.I.reset();
    AppData.I.refresh();
    Repo.I.touchLastSeen();
    _askNotifications();
  }

  /// Android 13+: o player da tela de bloqueio precisa da permissão de notificações.
  Future<void> _askNotifications() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final st = await Permission.notification.status;
      if (!st.isGranted && !st.isPermanentlyDenied) await Permission.notification.request();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    const pages = [HomeScreen(), DevotionalsListScreen(), FavoritesScreen(), ProfileScreen()];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayer(),
          Container(
        decoration: BoxDecoration(
          color: AppColors.background,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                _NavItem(icon: Icons.home_rounded, label: 'Início', selected: _index == 0, onTap: () => setTab(0)),
                _NavItem(
                    icon: Icons.menu_book_rounded, label: 'Devocionais', selected: _index == 1, onTap: () => setTab(1)),
                _NavItem(
                    icon: Icons.favorite_rounded, label: 'Favoritos', selected: _index == 2, onTap: () => setTab(2)),
                _NavItem(icon: Icons.person_rounded, label: 'Perfil', selected: _index == 3, onTap: () => setTab(3)),
              ],
            ),
          ),
        ),
      ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _NavItem({required this.icon, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accent : AppColors.textSecondary;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(label, style: AppTheme.body(12, color: color, weight: selected ? FontWeight.w700 : FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
