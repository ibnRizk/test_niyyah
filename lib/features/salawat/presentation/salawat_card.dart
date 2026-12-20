import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/home_widget_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/star_rosette.dart';
import '../../settings/presentation/widgets/home_widget_card.dart';
import '../../sync/presentation/app_gate_cubit.dart';
import '../domain/salawat.dart';
import 'salawat_cubit.dart';

/// Salawat on the Prophet ﷺ on the home screen: a counter to tap with each
/// one, today's progress, and a way to the intentions behind it.
class SalawatCard extends StatelessWidget {
  const SalawatCard({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<SalawatCubit>()..load(),
    child: const _SalawatView(),
  );
}

class _SalawatView extends StatefulWidget {
  const _SalawatView();

  @override
  State<_SalawatView> createState() => _SalawatViewState();
}

class _SalawatViewState extends State<_SalawatView> {
  /// Picks up what the home screen widget counted while the app was away.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<SalawatCubit>().load(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final friday = DateTime.now().weekday == DateTime.friday;

    return BlocListener<SalawatCubit, SalawatState>(
      listenWhen: (_, s) => s.justReachedGoal || s.saveFailed,
      listener: (context, s) {
        if (s.justReachedGoal) HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                s.saveFailed
                    ? context.tr('save_failed')
                    : context.tr('salawat_goal_reached', {'m': s.count.goal}),
              ),
            ),
          );
      },
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: BrandColors.gold.withValues(alpha: 0.55)),
        ),
        child: Stack(
          children: [
            PositionedDirectional(
              start: -50,
              bottom: -60,
              child: StarRosette(
                size: 170,
                color: BrandColors.gold.withValues(alpha: 0.12),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _Texts(friday: friday)),
                      const SizedBox(width: 12),
                      const _Counter(),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: _LinkButton(
                          icon: Icons.auto_awesome_outlined,
                          label: context.tr('salawat_intentions'),
                          onPressed: () => context.push(
                            AppRoutes.intention(salawatCategoryId),
                          ),
                        ),
                      ),
                      if (sl<HomeWidgetService>().isSupported &&
                          context.select(
                            (AppGateCubit g) =>
                                g.state.config.features.homeWidget,
                          )) ...[
                        _LinkButton(
                          icon: Icons.add_to_home_screen_rounded,
                          label: context.tr('salawat_add_widget'),
                          onPressed: () => HomeWidgetSheet.show(
                            context,
                            const HomeWidgetCard.salawat(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Texts extends StatelessWidget {
  const _Texts({required this.friday});
  final bool friday;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tone = context.tone('gold');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: tone.background,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            context.tr(friday ? 'salawat_friday_title' : 'salawat_title'),
            style: AppTextStyles.caption.copyWith(
              color: tone.foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          context.tr('salawat_phrase'),
          style: AppTextStyles.quote.copyWith(
            color: c.text,
            fontSize: 21,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          context.tr(friday ? 'salawat_friday' : 'salawat_virtue'),
          style: AppTextStyles.caption.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: 8),
        BlocSelector<SalawatCubit, SalawatState, SalawatCount>(
          selector: (s) => s.count,
          builder: (context, count) => Text(
            switch (count) {
              SalawatCount(today: 0) => context.tr('salawat_start'),
              SalawatCount(goalReached: true) => context.tr(
                'salawat_goal_done',
                {'n': count.today},
              ),
              _ => context.tr('salawat_progress', {
                'n': count.today,
                'm': count.goal,
              }),
            },
            style: AppTextStyles.label.copyWith(color: c.primary, fontSize: 13),
          ),
        ),
      ],
    );
  }
}

/// The round button to tap with each salawat, inside today's progress ring.
class _Counter extends StatelessWidget {
  const _Counter();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocSelector<SalawatCubit, SalawatState, SalawatCount>(
      selector: (s) => s.count,
      builder: (context, count) => Semantics(
        button: true,
        label: context.tr('salawat_tap'),
        value: context.tr('salawat_progress', {
          'n': count.today,
          'm': count.goal,
        }),
        child: ProgressRing(
          value: count.fraction,
          size: 96,
          stroke: 5,
          color: BrandColors.gold,
          trackColor: context.tone('gold').background,
          child: Material(
            color: c.primary,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                context.read<SalawatCubit>().tap();
              },
              child: SizedBox(
                width: 74,
                height: 74,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 160),
                    transitionBuilder: (child, a) =>
                        ScaleTransition(scale: a, child: child),
                    child: count.today == 0
                        ? Text(
                            'ﷺ',
                            key: const ValueKey(0),
                            style: AppTextStyles.quote.copyWith(
                              color: BrandColors.gold,
                              fontSize: 30,
                              height: 1.2,
                            ),
                          )
                        : Text(
                            context.numeral(count.today),
                            key: ValueKey(count.today),
                            style: AppTextStyles.headline.copyWith(
                              color: c.onPrimary,
                              fontSize: count.today >= 1000 ? 18 : 22,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LinkButton extends StatelessWidget {
  const _LinkButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    style: TextButton.styleFrom(
      foregroundColor: context.colors.primary,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      visualDensity: VisualDensity.compact,
    ),
    onPressed: onPressed,
    icon: Icon(icon, size: 16),
    label: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.label.copyWith(fontSize: 13),
    ),
  );
}
