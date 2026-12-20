import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/main_shell.dart';
import '../../../core/widgets/state_views.dart';
import '../../intentions/domain/entities/intention.dart';
import '../domain/entities/journal_entry.dart';
import 'journey_cubit.dart';

class JourneyScreen extends StatelessWidget {
  const JourneyScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<JourneyCubit>()..load(),
    child: Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<JourneyCubit, JourneyState>(
          builder: (context, state) => switch (state) {
            JourneyLoading() => const LoadingView(),
            JourneyError() => ErrorView(
              onRetry: () => context.read<JourneyCubit>().load(),
            ),
            JourneyLoaded() => _JourneyContent(state: state),
          },
        ),
      ),
    ),
  );
}

class _JourneyContent extends StatelessWidget {
  const _JourneyContent({required this.state});
  final JourneyLoaded state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = state.stats;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, navBarClearance),
      children: [
        Text(
          context.tr('journey_title'),
          style: AppTextStyles.title.copyWith(color: c.text, fontSize: 26),
        ),
        Text(
          context.tr('journey_subtitle'),
          style: AppTextStyles.caption.copyWith(
            color: c.textMuted,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 16),
        _StreakCard(stats: s),
        const SizedBox(height: 12),
        Row(
          children: [
            _StatTile(
              icon: Icons.favorite_outline_rounded,
              value: s.weekIntentions,
              label: context.tr('stat_week_intentions'),
            ),
            const SizedBox(width: 10),
            _StatTile(
              icon: Icons.task_alt_rounded,
              value: s.weekActions,
              label: context.tr('stat_week_actions'),
            ),
            const SizedBox(width: 10),
            _StatTile(
              icon: Icons.auto_awesome_outlined,
              value: s.intentionsPerAction,
              decimals: 1,
              label: context.tr('stat_per_action'),
            ),
          ],
        ),
        if (s.topCategories.isNotEmpty) ...[
          const SizedBox(height: 12),
          _TopCategories(stats: s, categories: state.categories),
        ],
        const SizedBox(height: 16),
        Text(
          context.tr('today'),
          style: AppTextStyles.label.copyWith(color: c.text, fontSize: 16),
        ),
        const SizedBox(height: 8),
        if (s.today.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.border),
            ),
            child: Text(
              context.tr('today_empty'),
              style: AppTextStyles.body.copyWith(color: c.textMuted),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.border),
            ),
            child: Column(
              children: [
                for (final (i, e) in s.today.indexed) ...[
                  if (i > 0) Divider(color: c.border, height: 1),
                  _TodayRow(entry: e, category: state.categories[e.categoryId]),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.stats});
  final JourneyStats stats;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: c.heroBackground,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('streak_label'),
                      style: AppTextStyles.caption.copyWith(
                        color: c.heroMuted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // A lone Arabic zero is just a dot; say it in words.
                    if (stats.streak == 0)
                      Text(
                        context.tr('streak_start'),
                        style: AppTextStyles.title.copyWith(color: c.heroText),
                      )
                    else
                      Text(
                        context.numeral(stats.streak),
                        style: AppTextStyles.number.copyWith(
                          color: c.heroText,
                          fontSize: 52,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0x38D99A2B),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: Color(0xFFF1C46F),
                  size: 28,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final d in stats.week)
                Expanded(
                  child: Semantics(
                    label:
                        '${DateFormat.EEEE(lang).format(d.day)}: ${context.tr('n_intentions', {'n': d.intentions})}',
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: isSameDay(d.day, DateTime.now())
                                ? (d.active
                                      ? const Color(0xFFF1C46F)
                                      : Colors.transparent)
                                : (d.active
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.12)),
                            borderRadius: BorderRadius.circular(12),
                            border: isSameDay(d.day, DateTime.now())
                                ? Border.all(color: Colors.white, width: 2)
                                : null,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isSameDay(d.day, DateTime.now())
                              ? context.tr('today')
                              : DateFormat.E(lang).format(d.day),
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 11,
                            color: isSameDay(d.day, DateTime.now())
                                ? c.heroText
                                : c.heroMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    this.decimals = 0,
  });

  final IconData icon;
  final num value;
  final int decimals;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: c.accent),
            const SizedBox(height: 10),
            Text(
              // A lone Arabic zero renders as a dot, so show a dash instead.
              value == 0 ? '—' : context.numeral(value, decimals: decimals),
              style: AppTextStyles.number.copyWith(color: c.text),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 2,
              style: AppTextStyles.caption.copyWith(color: c.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopCategories extends StatelessWidget {
  const _TopCategories({required this.stats, required this.categories});
  final JourneyStats stats;
  final Map<String, IntentionCategory> categories;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final top = stats.topCategories.take(4).toList();
    final max = top.first.count;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('where_most'),
            style: AppTextStyles.label.copyWith(color: c.text, fontSize: 14),
          ),
          const SizedBox(height: 10),
          for (final t in top)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    child: Text(
                      categories[t.categoryId]?.title.of(context.lang) ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        color: c.text,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: t.count / max,
                        minHeight: 10,
                        color: c.primary,
                        backgroundColor: c.border,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    context.numeral(t.count),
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

class _TodayRow extends StatelessWidget {
  const _TodayRow({required this.entry, required this.category});
  final JournalEntry entry;
  final IntentionCategory? category;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final time = context.clock(entry.createdAt.hour, entry.createdAt.minute);
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: category?.moment.of(context.lang) ?? '',
                style: AppTextStyles.label.copyWith(
                  color: c.text,
                  fontSize: 14,
                ),
                children: [
                  TextSpan(
                    text:
                        ' · ${context.tr('n_intentions', {'n': entry.intentionIds.length})}',
                    style: AppTextStyles.caption.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
          ),
          Text(time, style: AppTextStyles.caption.copyWith(color: c.textMuted)),
        ],
      ),
    );
  }
}
