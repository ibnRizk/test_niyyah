import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/star_rosette.dart';
import '../domain/adhkar.dart';
import 'adhkar_reminders_sheet.dart';
import 'wird_style.dart';
import 'cubit/adhkar_cubit.dart';
import 'cubit/wird_intention_cubit.dart';
import 'widgets/dhikr_card.dart';
import '../../../core/widgets/progress_ring.dart';
import 'widgets/wird_intention_card.dart';

/// The morning, evening or sleep wird, counted dhikr by dhikr.
class AdhkarScreen extends StatelessWidget {
  const AdhkarScreen({super.key, required this.period});
  final AdhkarPeriod period;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => sl<AdhkarCubit>(param1: period)..load()),
      BlocProvider(
        create: (_) => sl<WirdIntentionCubit>(param1: period)..load(),
      ),
    ],
    child: _AdhkarView(period: period),
  );
}

class _AdhkarView extends StatefulWidget {
  const _AdhkarView({required this.period});
  final AdhkarPeriod period;

  @override
  State<_AdhkarView> createState() => _AdhkarViewState();
}

class _AdhkarViewState extends State<_AdhkarView> {
  final _keys = <String, GlobalKey>{};

  GlobalKey _keyOf(String id) => _keys.putIfAbsent(id, GlobalKey.new);

  void _tap(Dhikr d) {
    HapticFeedback.selectionClick();
    context.read<AdhkarCubit>().tap(d.id);
  }

  /// Brings the next unfinished dhikr into view after one is completed.
  Future<void> _advance(AdhkarReady s) async {
    HapticFeedback.mediumImpact();
    final next = s.next;
    if (next == null) return;
    await Future<void>.delayed(const Duration(milliseconds: 280));
    final target = _keys[next.id]?.currentContext;
    if (target == null || !target.mounted) return;
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 480),
      curve: Curves.easeInOutCubic,
      alignment: 0.12,
    );
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('adhkar_reset')),
        content: Text(context.tr('adhkar_reset_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('adhkar_reset')),
          ),
        ],
      ),
    );
    if ((ok ?? false) && mounted) context.read<AdhkarCubit>().resetAll();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: BlocConsumer<AdhkarCubit, AdhkarState>(
        listenWhen: (prev, next) =>
            next is AdhkarReady &&
            (next.justCompleted != null || next.notice != null),
        listener: (context, state) {
          final s = state as AdhkarReady;
          if (s.notice == AdhkarNotice.saveFailed) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(context.tr('save_failed'))));
          }
          if (s.justCompleted == null) return;
          if (s.complete) {
            HapticFeedback.heavyImpact();
            _CompletionSheet.show(context, widget.period);
          } else {
            _advance(s);
          }
        },
        builder: (context, state) => switch (state) {
          AdhkarLoading() => const LoadingView(),
          AdhkarError() => ErrorView(
            onRetry: () => context.read<AdhkarCubit>().load(),
          ),
          AdhkarReady() => CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                leadingWidth: 68,
                leading: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 12),
                  child: Center(
                    child: CircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: context.tr('back'),
                      onPressed: () => context.pop(),
                    ),
                  ),
                ),
                title: Text(context.tr(widget.period.titleKey)),
                actions: [
                  IconButton(
                    tooltip: context.tr('adhkar_reminders'),
                    onPressed: () => AdhkarRemindersSheet.show(context),
                    icon: const Icon(Icons.alarm_rounded),
                  ),
                  IconButton(
                    tooltip: context.tr('adhkar_reset'),
                    onPressed: state.progress.counts.isEmpty
                        ? null
                        : _confirmReset,
                    icon: const Icon(Icons.restart_alt_rounded),
                  ),
                  const SizedBox(width: 8),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(4),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: state.fraction),
                    duration: const Duration(milliseconds: 380),
                    builder: (context, v, _) => LinearProgressIndicator(
                      value: v,
                      minHeight: 4,
                      color: c.primary,
                      backgroundColor: c.border,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    children: [
                      _ProgressHero(period: widget.period, state: state),
                      const WirdIntentionCard(),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                sliver: SliverList.separated(
                  itemCount: state.adhkar.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final d = state.adhkar[i];
                    return DhikrCard(
                      key: _keyOf(d.id),
                      dhikr: d,
                      index: i + 1,
                      count: state.progress.countOf(d.id),
                      onTap: () => _tap(d),
                      onReset: () =>
                          context.read<AdhkarCubit>().resetDhikr(d.id),
                    );
                  },
                ),
              ),
            ],
          ),
        },
      ),
    );
  }
}

class _ProgressHero extends StatelessWidget {
  const _ProgressHero({required this.period, required this.state});
  final AdhkarPeriod period;
  final AdhkarReady state;

  @override
  Widget build(BuildContext context) {
    final percent = (state.fraction * 100).round();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: period.heroColors,
        ),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -60,
            top: -60,
            child: Opacity(
              opacity: 0.5,
              child: StarRosette(
                size: 220,
                color: Colors.white.withValues(alpha: 0.12),
                dotColor: BrandColors.gold.withValues(alpha: 0.35),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                ProgressRing(
                  value: state.fraction,
                  size: 92,
                  stroke: 7,
                  color: BrandColors.gold,
                  trackColor: Colors.white.withValues(alpha: 0.14),
                  child: state.complete || state.done == 0
                      ? Icon(
                          state.complete ? Icons.check_rounded : period.icon,
                          color: BrandColors.gold,
                          size: state.complete ? 40 : 34,
                        )
                      : Text(
                          '${context.numeral(percent)}٪',
                          style: AppTextStyles.headline.copyWith(
                            color: Colors.white,
                            fontSize: 20,
                          ),
                        ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(period.icon, size: 16, color: BrandColors.gold),
                          const SizedBox(width: 6),
                          Text(
                            context.tr(period.timeKey),
                            style: AppTextStyles.caption.copyWith(
                              color: const Color(0xFFBFDDD3),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        state.complete
                            ? context.tr('adhkar_complete_title')
                            : state.done == 0
                            ? context.tr('adhkar_total', {'m': state.total})
                            : context.tr('adhkar_progress', {
                                'n': state.done,
                                'm': state.total,
                              }),
                        style: AppTextStyles.title.copyWith(
                          color: Colors.white,
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.tr(
                          state.complete
                              ? 'adhkar_complete_short'
                              : 'adhkar_tap_hint',
                        ),
                        style: AppTextStyles.caption.copyWith(
                          color: const Color(0xFFBFDDD3),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletionSheet extends StatelessWidget {
  const _CompletionSheet({required this.period});
  final AdhkarPeriod period;

  static Future<void> show(BuildContext context, AdhkarPeriod period) =>
      showAppSheet<void>(context, (_) => _CompletionSheet(period: period));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppSheet(
      title: context.tr('adhkar_complete_title'),
      footer: PrimaryButton(
        label: context.tr('back_home'),
        icon: Icons.home_rounded,
        onPressed: () {
          Navigator.of(context).pop();
          context.go(AppRoutes.home);
        },
      ),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: c.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(period.icon, size: 40, color: c.primary),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('adhkar_complete_body'),
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(
              color: c.textMuted,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 16),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              context.tr('quote_adhkar_complete'),
              textAlign: TextAlign.center,
              style: AppTextStyles.quote.copyWith(color: c.quote, fontSize: 20),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr('adhkar_complete_source'),
            style: AppTextStyles.caption.copyWith(color: c.textMuted),
          ),
        ],
      ),
    );
  }
}
