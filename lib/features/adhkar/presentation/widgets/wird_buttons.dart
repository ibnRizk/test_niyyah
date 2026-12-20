import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../domain/adhkar.dart';
import '../wird_style.dart';
import '../cubit/adhkar_overview_cubit.dart';
import '../../../../core/widgets/progress_ring.dart';

/// The morning, evening and sleep wirds on the home screen, with today's
/// progress.
class WirdButtons extends StatelessWidget {
  const WirdButtons({super.key, this.periods = AdhkarPeriod.values});

  /// The wirds shown, in this order.
  final List<AdhkarPeriod> periods;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<AdhkarOverviewCubit>()..load(),
    child: BlocBuilder<AdhkarOverviewCubit, AdhkarOverviewState>(
      builder: (context, state) {
        final now = AdhkarPeriod.suggestedAt(DateTime.now());
        return Row(
          children: [
            for (final p in periods) ...[
              if (p != periods.first) const SizedBox(width: 8),
              Expanded(
                child: _WirdButton(
                  period: p,
                  summary: state.summaries[p],
                  isNow: p == now,
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class _WirdButton extends StatelessWidget {
  const _WirdButton({
    required this.period,
    required this.summary,
    required this.isNow,
  });

  final AdhkarPeriod period;
  final WirdSummary? summary;
  final bool isNow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tone = context.tone(period.tone);
    final s = summary;
    final status = switch (s) {
      null => context.tr('adhkar_start'),
      WirdSummary(complete: true) => context.tr('adhkar_done'),
      WirdSummary(done: 0) => context.tr('adhkar_start'),
      _ => context.tr('adhkar_progress', {'n': s.done, 'm': s.total}),
    };
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: isNow ? c.primary : c.border,
          width: isNow ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.adhkar(period.name)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
          child: Column(
            children: [
              ProgressRing(
                value: s?.fraction ?? 0,
                size: 46,
                stroke: 3.5,
                color: s?.complete ?? false ? c.primary : tone.foreground,
                trackColor: tone.background,
                child: Icon(
                  s?.complete ?? false ? Icons.check_rounded : period.icon,
                  size: 20,
                  color: s?.complete ?? false ? c.primary : tone.foreground,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.tr(period.titleKey),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTextStyles.label.copyWith(
                  color: c.text,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isNow && !(s?.complete ?? false) ? context.tr('now') : status,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(
                  color: isNow ? c.primary : c.textMuted,
                  fontWeight: isNow ? FontWeight.w600 : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
