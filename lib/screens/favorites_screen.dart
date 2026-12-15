import 'package:flutter/material.dart';

import '../data/app_data.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/devotional_tile.dart';
import 'home_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});
  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late Future<List<Devotional>> _future = Repo.I.favorites();
  int _lastCount = -1;

  @override
  void initState() {
    super.initState();
    AppData.I.addListener(_onData);
  }

  void _onData() {
    // a lista de favoritos mudou em outra tela: busca de novo
    if (AppData.I.favorites.length != _lastCount && mounted) {
      setState(() => _future = Repo.I.favorites());
    }
  }

  @override
  void dispose() {
    AppData.I.removeListener(_onData);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async {
          setState(() => _future = Repo.I.favorites());
          await _future;
        },
        child: FutureBuilder<List<Devotional>>(
          future: _future,
          builder: (context, snap) {
            if (snap.hasData) _lastCount = snap.data!.length;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Text('Favoritos', style: AppTheme.heading(26)),
                const SizedBox(height: 4),
                Text('Os devocionais que você salvou.', style: AppTheme.body(14)),
                const SizedBox(height: 20),
                if (snap.connectionState != ConnectionState.done)
                  const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
                else if (snap.hasError)
                  Text(friendlyError(snap.error!), style: AppTheme.body(14, color: AppColors.danger))
                else if (snap.data!.isEmpty)
                  CardBox(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const IconBadge(Icons.bookmark_border_rounded),
                        const SizedBox(height: 12),
                        Text('Nenhum favorito ainda', style: AppTheme.heading(16)),
                        const SizedBox(height: 4),
                        Text('Toque no marcador dentro de um devocional para salvá-lo aqui.',
                            textAlign: TextAlign.center, style: AppTheme.body(13)),
                      ],
                    ),
                  )
                else
                  ...snap.data!.map((d) => DevotionalTile(devotional: d, onTap: () => openDevotional(context, d))),
              ],
            );
          },
        ),
      ),
    );
  }
}
