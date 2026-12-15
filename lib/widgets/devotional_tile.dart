import 'package:flutter/material.dart';

import '../data/app_data.dart';
import '../data/models.dart';
import '../theme.dart';
import 'common.dart';

class DevotionalTile extends StatelessWidget {
  final Devotional devotional;
  final VoidCallback onTap;
  const DevotionalTile({super.key, required this.devotional, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final d = devotional;
    final done = AppData.I.completed.contains(d.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CardBox(
        padding: const EdgeInsets.all(12),
        onTap: onTap,
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(width: 64, height: 64, child: NetImage(d.imageUrl)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Dia ${d.dayOfYear}  •  ${d.dateLabel}', style: AppTheme.body(11)),
                  const SizedBox(height: 3),
                  Text(d.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTheme.heading(15)),
                  if ((d.verseRef ?? '').isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(d.verseRef!, style: AppTheme.body(12, color: AppColors.accent)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            done
                ? const Icon(Icons.check_circle_rounded, color: AppColors.success)
                : const Icon(Icons.play_circle_outline_rounded, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
