import 'package:flutter/material.dart';

import '../data/app_data.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/devotional_tile.dart';
import 'home_screen.dart';

class DevotionalsListScreen extends StatefulWidget {
  const DevotionalsListScreen({super.key});
  @override
  State<DevotionalsListScreen> createState() => _DevotionalsListScreenState();
}

class _DevotionalsListScreenState extends State<DevotionalsListScreen> {
  late Future<List<Devotional>> _future = Repo.I.allDevotionals();

  Future<void> _reload() async {
    setState(() => _future = Repo.I.allDevotionals());
    await _future;
  }

  @override
  void initState() {
    super.initState();
    // recarrega quando o estado geral muda (ex.: depois de concluir um devocional)
    AppData.I.addListener(_onData);
  }

  void _onData() {
    if (mounted) setState(() {});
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
        onRefresh: _reload,
        child: FutureBuilder<List<Devotional>>(
          future: _future,
          builder: (context, snap) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Text('Devocionais', style: AppTheme.heading(26)),
                const SizedBox(height: 4),
                Text('Todos os dias da sua jornada.', style: AppTheme.body(14)),
                const SizedBox(height: 20),
                if (snap.connectionState != ConnectionState.done)
                  const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
                else if (snap.hasError)
                  Text(friendlyError(snap.error!), style: AppTheme.body(14, color: AppColors.danger))
                else if (snap.data!.isEmpty)
                  CardBox(
                    padding: const EdgeInsets.all(24),
                    child: Text('Nenhum devocional publicado ainda.',
                        textAlign: TextAlign.center, style: AppTheme.body(14)),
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
