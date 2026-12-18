import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../data/app_data.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'devotional_screen.dart';
import 'main_shell.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppData.I,
      builder: (context, _) {
        final d = AppData.I;
        return SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: d.refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                _Header(profile: d.profile),
                const SizedBox(height: 22),
                if (d.loading)
                  const Padding(padding: EdgeInsets.all(60), child: Center(child: CircularProgressIndicator()))
                else ...[
                  if (d.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(d.error!, style: AppTheme.body(13, color: AppColors.danger)),
                    ),
                  _TodayCard(devotional: d.today, weekCount: d.stats.weekCount),
                  const SizedBox(height: 28),
                  const SectionTitle('Ações rápidas'),
                  _QuickActions(today: d.today),
                  if (d.inProgress != null) ...[
                    const SizedBox(height: 28),
                    const SectionTitle('Continue de onde parou'),
                    _ContinueCard(item: d.inProgress!),
                  ],
                  const SizedBox(height: 28),
                  const SectionTitle('Sua consistência'),
                  _ConsistencyCard(stats: d.stats),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

void openDevotional(BuildContext context, Devotional d) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => DevotionalScreen(devotional: d)));
}

class _Header extends StatelessWidget {
  final Profile? profile;
  const _Header({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Center(child: AppLogo(size: 64)),
        const SizedBox(height: 16),
        Row(
          children: [
            GestureDetector(
              onTap: () => MainShell.goToTab(context, 3),
              child: CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.surfaceAlt,
                backgroundImage: (profile?.avatarUrl ?? '').isNotEmpty ? NetworkImage(profile!.avatarUrl!) : null,
                child: (profile?.avatarUrl ?? '').isEmpty
                    ? Icon(Icons.person, color: AppColors.textSecondary)
                    : null,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Fala, ${profile?.firstName ?? ''}! 👋', style: AppTheme.heading(24)),
                  const SizedBox(height: 2),
                  Text('Hoje é dia de vencer mais uma batalha.', style: AppTheme.body(14)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TodayCard extends StatelessWidget {
  final Devotional? devotional;
  final int weekCount;
  const _TodayCard({required this.devotional, required this.weekCount});

  @override
  Widget build(BuildContext context) {
    final d = devotional;
    if (d == null) {
      return CardBox(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const IconBadge(Icons.hourglass_empty_rounded),
            const SizedBox(height: 12),
            Text('O devocional de hoje ainda não foi publicado.',
                textAlign: TextAlign.center, style: AppTheme.heading(16)),
            const SizedBox(height: 4),
            Text('Volte daqui a pouco.', style: AppTheme.body(13)),
          ],
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.18), blurRadius: 30, offset: const Offset(0, 10))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: AppColors.surface,
        child: InkWell(
          onTap: () => openDevotional(context, d),
          child: Column(
            children: [
              SizedBox(
                height: 230,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    NetImage(d.imageUrl),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xEE0A0A1A)],
                          stops: [0.3, 1],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      top: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.primary.withOpacity(0.5)),
                        ),
                        child: Text('DEVOCIONAL DO DIA',
                            style: AppTheme.body(10, color: const Color(0xFFB8C0FF), weight: FontWeight.w700)
                                .copyWith(letterSpacing: 1)),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 14,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.title, style: AppTheme.heading(22, color: Colors.white)),
                          if ((d.verseText ?? '').isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text.rich(
                              TextSpan(children: [
                                TextSpan(text: '"${d.verseText}"'),
                                if ((d.verseRef ?? '').isNotEmpty)
                                  TextSpan(
                                      text: ' — ${d.verseRef}',
                                      style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700)),
                              ]),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(13, color: const Color(0xFFD5D5E5)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Row(
                  children: [
                    const IconBadge(Icons.headphones_rounded, size: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Ouça seu devocional diário', style: AppTheme.heading(14)),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text('$weekCount/7 esta semana', style: AppTheme.body(12)),
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 70,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: weekCount / 7,
                                    minHeight: 4,
                                    backgroundColor: AppColors.border,
                                    color: AppColors.violet,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 46,
                      height: 46,
                      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.gradient),
                      child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final Devotional? today;
  const _QuickActions({required this.today});

  @override
  Widget build(BuildContext context) {
    Widget tile(IconData icon, Color color, String title, String sub, VoidCallback onTap) => Expanded(
          child: CardBox(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconBadge(icon, color: color),
                const SizedBox(height: 14),
                Text(title, style: AppTheme.heading(15)),
                const SizedBox(height: 2),
                Text(sub, style: AppTheme.body(12)),
              ],
            ),
          ),
        );

    return Column(
      children: [
        Row(children: [
          tile(Icons.menu_book_rounded, AppColors.accent, 'Devocional de hoje', 'Palavra do dia', () {
            if (today != null) {
              openDevotional(context, today!);
            } else {
              showMessage(context, 'O devocional de hoje ainda não foi publicado.');
            }
          }),
          const SizedBox(width: 12),
          tile(Icons.auto_stories_rounded, AppColors.violet, 'Todos os devocionais', 'Dias anteriores',
              () => MainShell.goToTab(context, 1)),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          tile(Icons.groups_rounded, AppColors.success, 'Comunidade', 'Grupo no WhatsApp', () async {
            if (AppConfig.communityWhatsappUrl.isEmpty) {
              showMessage(context, 'O link da comunidade será liberado em breve.');
              return;
            }
            await launchUrl(Uri.parse(AppConfig.communityWhatsappUrl), mode: LaunchMode.externalApplication);
          }),
          const SizedBox(width: 12),
          tile(Icons.favorite_rounded, const Color(0xFFF472B6), 'Favoritos', 'Salvos por você',
              () => MainShell.goToTab(context, 2)),
        ]),
      ],
    );
  }
}

class _ContinueCard extends StatelessWidget {
  final InProgress item;
  const _ContinueCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final d = item.devotional;
    return CardBox(
      padding: const EdgeInsets.all(12),
      onTap: () => openDevotional(context, d),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(width: 72, height: 72, child: NetImage(d.imageUrl)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(children: [
                    if ((d.theme ?? '').isNotEmpty)
                      TextSpan(
                          text: '${d.theme!.toUpperCase()}  •  ',
                          style: const TextStyle(color: AppColors.violet, fontWeight: FontWeight.w700)),
                    TextSpan(text: 'Dia ${d.dayOfYear}'),
                    if ((d.verseRef ?? '').isNotEmpty) TextSpan(text: '  •  ${d.verseRef}'),
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(11),
                ),
                const SizedBox(height: 4),
                Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.heading(15)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: item.fraction,
                    minHeight: 4,
                    backgroundColor: AppColors.border,
                    color: AppColors.violet,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.surfaceAlt, border: Border.all(color: AppColors.border)),
            child: const Icon(Icons.play_arrow_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _ConsistencyCard extends StatelessWidget {
  final UserStats stats;
  const _ConsistencyCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    const labels = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];
    final todayIdx = DateTime.now().weekday % 7; // DateTime: seg=1..dom=7 -> dom=0
    final s = stats.streak;
    final title = s == 0 ? 'Comece sua sequência hoje' : '$s ${s == 1 ? 'dia seguido' : 'dias seguidos'}! 🔥';
    final sub = s == 0
        ? 'Conclua o devocional de hoje para acender a chama.'
        : 'Você está no caminho certo. Continue firme!';
    return CardBox(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.local_fire_department_rounded, color: Color(0xFFF59E0B), size: 26),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: AppTheme.heading(19))),
          ]),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final done = stats.weekDays.contains(i);
              final isToday = i == todayIdx;
              return Column(
                children: [
                  Text(labels[i], style: AppTheme.body(11, color: isToday ? AppColors.textPrimary : AppColors.textSecondary)),
                  const SizedBox(height: 8),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: done ? AppColors.gradient : null,
                      color: done ? null : AppColors.surfaceAlt,
                      border: isToday && !done ? Border.all(color: AppColors.primary) : null,
                    ),
                    child: done
                        ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                        : Icon(Icons.circle, color: AppColors.border, size: 6),
                  ),
                ],
              );
            }),
          ),
          const SizedBox(height: 14),
          Text(sub, style: AppTheme.body(13)),
        ],
      ),
    );
  }
}
