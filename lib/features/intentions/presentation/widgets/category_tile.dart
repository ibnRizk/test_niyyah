import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../domain/entities/intention.dart';
import 'category_visuals.dart';

/// Compact square tile for the home grid.
class CategoryTile extends StatelessWidget {
  const CategoryTile({
    super.key,
    required this.category,
    required this.onTap,
    this.isNow = false,
  });

  final IntentionCategory category;
  final VoidCallback onTap;

  /// Marks the action suggested for this time of day.
  final bool isNow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label:
          '${category.moment.of(context.lang)}, '
          '${context.tr('n_intentions', {'n': category.intentions.length})}',
      excludeSemantics: true,
      child: TapCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        borderColor: isNow ? c.primary : null,
        borderWidth: isNow ? 1.5 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                CategoryBadge(
                  icon: category.icon,
                  tone: category.tone,
                  size: 34,
                ),
                const Spacer(),
                if (isNow)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: c.primarySoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      context.tr('now'),
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 10,
                        color: c.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              category.title.of(context.lang),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.label.copyWith(fontSize: 14, color: c.text),
            ),
            Text(
              context.tr('n_intentions', {'n': category.intentions.length}),
              style: AppTextStyles.caption.copyWith(
                fontSize: 11,
                color: c.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Wide row tile for the library grid.
class CategoryRowTile extends StatelessWidget {
  const CategoryRowTile({
    super.key,
    required this.category,
    required this.onTap,
  });

  final IntentionCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TapCard(
      onTap: onTap,
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Row(
        children: [
          CategoryBadge(icon: category.icon, tone: category.tone),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.title.of(context.lang),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(color: c.text),
                ),
                Text(
                  context.tr('n_intentions', {'n': category.intentions.length}),
                  style: AppTextStyles.caption.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
