import 'dart:async';

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/home_widget_service.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../../../core/utils/hijri_date.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/main_shell.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../sync/presentation/app_gate_cubit.dart';
import '../../../sync/presentation/feature_gate.dart';
import '../../../adhkar/presentation/widgets/wird_buttons.dart';
import '../../../journal/presentation/widgets/streak_strip.dart';
import '../../../salawat/presentation/salawat_card.dart';
import '../../../settings/presentation/widgets/home_widget_card.dart';
import '../cubit/home_cubit.dart';
import '../widgets/category_tile.dart';
import '../widgets/intention_of_day_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<HomeCubit>()..load(),
    child: const _HomeView(),
  );
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, state) => switch (state) {
            HomeLoading() => const LoadingView(),
            HomeError() => ErrorView(
              onRetry: () => context.read<HomeCubit>().load(),
            ),
            HomeLoaded() => _HomeContent(state: state),
          },
        ),
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.state});
  final HomeLoaded state;

  /// The grid shows five actions and a "see all" tile.
  static const _gridCount = 5;

  Future<void> _intend(BuildContext context) async {
    unawaited(HapticFeedback.mediumImpact());
    final messenger = ScaffoldMessenger.of(context);
    final accepted = context.tr('accepted_title');
    final failed = context.tr('save_failed');
    final saved = await context.read<HomeCubit>().intend();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(saved ? accepted : failed),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final day = state.intentionOfDay;
    final actions = state.quickActions.take(_gridCount).toList();

    return RefreshIndicator(
      color: c.primary,
      onRefresh: () => context.read<HomeCubit>().load(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, navBarClearance),
        children: [
          FadeInDown(
            duration: const Duration(milliseconds: 400),
            child: const _Header(),
          ),
          const SizedBox(height: 16),
          if (day != null)
            FadeInUp(
              duration: const Duration(milliseconds: 450),
              child: AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween(begin: 0.97, end: 1.0).animate(animation),
                      child: child,
                    ),
                  ),
                  child: IntentionOfDayCard(
                    key: ValueKey(day.id),
                    intention: day,
                    category: state.categoryOf(day),
                    onIntend: () => _intend(context),
                    onOpen: () => context.push(
                      AppRoutes.intention(day.categoryId, highlight: day.id),
                    ),
                    onAddWidget:
                        sl<HomeWidgetService>().isSupported &&
                            context.select(
                              (AppGateCubit g) =>
                                  g.state.config.features.homeWidget,
                            )
                        ? () => HomeWidgetSheet.show(
                            context,
                            const HomeWidgetCard.intention(),
                          )
                        : null,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          FeatureGate(
            feature: (f) => f.adhkar,
            child: const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: WirdButtons(),
            ),
          ),
          FeatureGate(feature: (f) => f.salawat, child: const SalawatCard()),
          const SizedBox(height: 22),
          Text(
            context.tr('what_now'),
            style: AppTextStyles.headline.copyWith(color: c.text),
          ),
          const SizedBox(height: 10),
          _SearchEntry(onTap: () => context.go(AppRoutes.library)),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.98,
            children: [
              for (final category in actions)
                CategoryTile(
                  category: category,
                  isNow: category.id == state.suggested?.id,
                  onTap: () => context.push(AppRoutes.intention(category.id)),
                ),
              _AllActionsTile(onTap: () => context.go(AppRoutes.library)),
            ],
          ),
          const SizedBox(height: 16),
          StreakStrip(
            stats: state.stats,
            onTap: () => context.go(AppRoutes.journey),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = DateTime.now();
    final lang = context.lang;
    final hijri = HijriDate.fromGregorian(now);
    final weekday = DateFormat.EEEE(lang).format(now);
    final date =
        '$weekday · ${context.numeral(hijri.day)} ${hijri.monthName(lang)} '
        '${context.numeral(hijri.year)}';

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                date,
                style: AppTextStyles.caption.copyWith(
                  color: c.textMuted,
                  fontSize: 13,
                ),
              ),
              Text(
                context.tr('greeting'),
                style: AppTextStyles.title.copyWith(color: c.text),
              ),
            ],
          ),
        ),
        CircleIconButton(
          icon: Icons.tune_rounded,
          tooltip: context.tr('settings'),
          onPressed: () => context.push(AppRoutes.settings),
        ),
      ],
    );
  }
}

class _SearchEntry extends StatelessWidget {
  const _SearchEntry({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: context.tr('search_actions_hint'),
      excludeSemantics: true,
      child: TapCard(
        onTap: onTap,
        radius: 16,
        borderColor: c.borderStrong,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(Icons.search_rounded, color: c.textMuted, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.tr('search_actions_hint'),
                style: AppTextStyles.body.copyWith(color: c.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllActionsTile extends StatelessWidget {
  const _AllActionsTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TapCard(
      onTap: onTap,
      color: Colors.transparent,
      borderColor: c.borderStrong,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.add_rounded, color: c.primary, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('all_actions'),
            style: AppTextStyles.label.copyWith(fontSize: 14, color: c.primary),
          ),
        ],
      ),
    );
  }
}
