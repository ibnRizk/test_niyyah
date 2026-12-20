import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../domain/entities/intention.dart';
import 'category_visuals.dart';

/// Two-column grid to pick one action, each with its icon.
class CategoryPicker extends StatelessWidget {
  const CategoryPicker({
    super.key,
    required this.categories,
    required this.selectedId,
    required this.onSelected,
    this.useMoment = false,
  });

  final List<IntentionCategory> categories;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  /// Shows "قبل الأكل" instead of "الطعام".
  final bool useMoment;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 10.0;
        final width = (box.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final cat in categories)
              SizedBox(
                width: width,
                child: _Option(
                  category: cat,
                  label: (useMoment ? cat.moment : cat.title).of(lang),
                  selected: cat.id == selectedId,
                  onTap: () => onSelected(cat.id),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.category,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IntentionCategory category;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tone = context.tone(category.tone);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? c.primarySoft : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? c.primary : c.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 12, 10),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: tone.background,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    categoryIcon(category.icon),
                    size: 17,
                    color: tone.foreground,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.label.copyWith(
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? c.primary : c.text,
                    ),
                  ),
                ),
                AnimatedScale(
                  scale: selected ? 1 : 0,
                  duration: const Duration(milliseconds: 160),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: c.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
