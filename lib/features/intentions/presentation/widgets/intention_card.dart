import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../favorites/presentation/favorites_cubit.dart';
import '../../domain/entities/intention.dart';
import 'evidence_text.dart';

/// An intention with its action, evidence and a favorite toggle.
class IntentionCard extends StatelessWidget {
  const IntentionCard({
    super.key,
    required this.intention,
    required this.categoryTitle,
    required this.onTap,
    this.onDelete,
  });

  final Intention intention;
  final String categoryTitle;
  final VoidCallback onTap;

  /// Shown for the user's own intentions.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final evidence = intention.evidence;

    return TapCard(
      onTap: onTap,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 6, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  categoryTitle,
                  style: AppTextStyles.caption.copyWith(
                    color: c.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              if (onDelete != null)
                IconButton(
                  tooltip: context.tr('delete'),
                  onPressed: onDelete,
                  icon: Icon(Icons.delete_outline_rounded, color: c.textMuted),
                ),
              BlocSelector<FavoritesCubit, FavoritesState, bool>(
                selector: (s) => s.contains(intention.id),
                builder: (context, fav) => IconButton(
                  tooltip: context.tr(fav ? 'remove_favorite' : 'add_favorite'),
                  onPressed: () =>
                      context.read<FavoritesCubit>().toggle(intention.id),
                  icon: Icon(
                    fav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: fav ? c.danger : c.textMuted,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  intention.title.of(context.lang),
                  style: AppTextStyles.label.copyWith(
                    color: c.text,
                    fontSize: 16,
                  ),
                ),
                if (evidence != null) ...[
                  const SizedBox(height: 6),
                  EvidenceText(evidence: evidence, fontSize: 16),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
