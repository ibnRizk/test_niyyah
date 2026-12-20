import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../../../core/utils/share_text.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/geometric_pattern.dart';
import '../../../favorites/presentation/favorites_cubit.dart';
import '../../domain/entities/intention.dart';
import 'evidence_text.dart';

/// The emerald hero card: today's intention with "نويت", favorite and share.
class IntentionOfDayCard extends StatelessWidget {
  const IntentionOfDayCard({
    super.key,
    required this.intention,
    required this.category,
    required this.onIntend,
    required this.onOpen,
    this.onAddWidget,
  });

  final Intention intention;
  final IntentionCategory? category;
  final VoidCallback onIntend;

  /// Opens the full session of this action.
  final VoidCallback onOpen;

  /// Shows how to put this on the home screen; null where widgets are not
  /// supported.
  final VoidCallback? onAddWidget;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final evidence = intention.evidence;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.heroBackground,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -60,
            top: -50,
            child: GeometricPattern(
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        context.tr('intention_of_day'),
                        style: AppTextStyles.caption.copyWith(
                          color: c.heroText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (category != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        category!.title.of(lang),
                        style: AppTextStyles.caption.copyWith(
                          color: c.heroMuted,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onOpen,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        intention.title.of(lang),
                        style: AppTextStyles.headline.copyWith(
                          color: c.heroText,
                          fontSize: 19,
                        ),
                      ),
                      if (evidence != null) ...[
                        const SizedBox(height: 8),
                        EvidenceText(
                          evidence: evidence,
                          color: c.heroText.withValues(alpha: 0.9),
                          sourceColor: c.heroMuted,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    PrimaryButton(
                      label: context.tr('intend'),
                      icon: Icons.check_rounded,
                      height: 44,
                      background: Colors.white,
                      foreground: c.heroBackground,
                      onPressed: onIntend,
                    ),
                    const SizedBox(width: 10),
                    BlocSelector<FavoritesCubit, FavoritesState, bool>(
                      selector: (s) => s.contains(intention.id),
                      builder: (context, isFavorite) => CircleIconButton(
                        icon: isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        tooltip: context.tr(
                          isFavorite ? 'remove_favorite' : 'add_favorite',
                        ),
                        foreground: c.heroText,
                        background: Colors.transparent,
                        borderColor: Colors.white.withValues(alpha: 0.3),
                        onPressed: () =>
                            context.read<FavoritesCubit>().toggle(intention.id),
                      ),
                    ),
                    const SizedBox(width: 10),
                    CircleIconButton(
                      icon: Icons.ios_share_rounded,
                      tooltip: context.tr('share'),
                      foreground: c.heroText,
                      background: Colors.transparent,
                      borderColor: Colors.white.withValues(alpha: 0.3),
                      onPressed: () => shareIntention(
                        intention: intention,
                        languageCode: lang,
                        footer: context.tr('share_footer'),
                      ),
                    ),
                    if (onAddWidget case final add?) ...[
                      const SizedBox(width: 10),
                      CircleIconButton(
                        icon: Icons.add_to_home_screen_rounded,
                        tooltip: context.tr('widget_sheet_title'),
                        foreground: c.heroText,
                        background: Colors.transparent,
                        borderColor: Colors.white.withValues(alpha: 0.3),
                        onPressed: add,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
