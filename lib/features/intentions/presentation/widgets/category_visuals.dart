import 'package:flutter/material.dart';

import '../../../../core/theme/theme_extensions.dart';

/// Maps the icon keys of the content file to icons.
IconData categoryIcon(String key) => switch (key) {
  'sunrise' => Icons.wb_twilight_rounded,
  'food' => Icons.restaurant_rounded,
  'work' => Icons.work_outline_rounded,
  'book' => Icons.menu_book_rounded,
  'moon' => Icons.bedtime_outlined,
  'pulse' => Icons.directions_run_rounded,
  'home' => Icons.family_restroom_rounded,
  'road' => Icons.route_rounded,
  'hand' => Icons.volunteer_activism_outlined,
  'mosque' => Icons.mosque_outlined,
  'crescent' => Icons.nights_stay_outlined,
  'dhikr' => Icons.auto_awesome_outlined,
  'salawat' => Icons.favorite_border_rounded,
  _ => Icons.label_outline_rounded,
};

/// The tinted rounded square holding a category icon.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({
    super.key,
    required this.icon,
    required this.tone,
    this.size = 40,
  });

  final String icon;
  final String tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = context.tone(tone);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: t.background,
        borderRadius: BorderRadius.circular(size * 0.33),
      ),
      child: Icon(categoryIcon(icon), size: size * 0.5, color: t.foreground),
    );
  }
}
