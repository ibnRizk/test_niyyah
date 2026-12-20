import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../domain/entities/journal_entry.dart';

/// Streak, today's count and the last seven days as bars.
class StreakStrip extends StatelessWidget {
  const StreakStrip({super.key, required this.stats, required this.onTap});

  final JourneyStats stats;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final title = stats.streak == 0
        ? context.tr('streak_start')
        : context.tr('streak_days', {'n': stats.streak});
    final subtitle = stats.todayIntentions == 0
        ? context.tr('today_none')
        : context.tr('today_count', {'n': stats.todayIntentions});

    return TapCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.accentSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.local_fire_department_rounded,
              color: c.accent,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.label.copyWith(color: c.text)),
                Text(
                  subtitle,
                  style: AppTextStyles.caption.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
          ExcludeSemantics(
            child: Row(
              children: [
                for (final d in stats.week) ...[
                  Container(
                    width: 8,
                    height: 24,
                    decoration: BoxDecoration(
                      color: d.active ? c.primary : c.borderStrong,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
