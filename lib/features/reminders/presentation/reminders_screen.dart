import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/main_shell.dart';
import '../../../core/widgets/state_views.dart';
import '../../adhkar/domain/adhkar.dart';
import '../../adhkar/presentation/adhkar_reminders_sheet.dart';
import '../../adhkar/presentation/wird_style.dart';
import '../../intentions/domain/entities/intention.dart';
import '../../sync/presentation/app_gate_cubit.dart';
import '../../sync/presentation/feature_gate.dart';
import '../domain/reminder.dart';
import 'reminder_editor_sheet.dart';
import 'reminders_cubit.dart';

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<RemindersCubit>()..load(),
    child: const _RemindersView(),
  );
}

class _RemindersView extends StatelessWidget {
  const _RemindersView();

  Future<void> _edit(
    BuildContext context,
    RemindersState state, [
    Reminder? reminder,
  ]) async {
    final cubit = context.read<RemindersCubit>();
    final result = await ReminderEditorSheet.show(
      context,
      categories: state.categories,
      initial: reminder,
    );
    if (result != null) await cubit.save(result);
  }

  void _addSuggestion(
    BuildContext context,
    IntentionCategory category,
    int hour,
    int minute,
  ) {
    final lang = context.lang;
    context.read<RemindersCubit>().save(
      Reminder(
        title: category.moment.of(lang),
        body: context.tr('reminder_body', {
          'n': category.intentions.length,
          'action': category.moment.of(lang),
        }),
        hour: hour,
        minute: minute,
        categoryId: category.id,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocConsumer<RemindersCubit, RemindersState>(
          listenWhen: (_, s) => s.notice != RemindersNotice.none,
          listener: (context, state) {
            final key = switch (state.notice) {
              RemindersNotice.saved => 'reminder_saved',
              RemindersNotice.permissionDenied => 'notifications_denied',
              RemindersNotice.failed => 'save_failed',
              RemindersNotice.none => null,
            };
            if (key == null) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(context.tr(key))));
          },
          builder: (context, state) {
            if (state.status == RemindersStatus.loading) {
              return const LoadingView();
            }
            if (state.status == RemindersStatus.error) {
              return ErrorView(
                onRetry: () => context.read<RemindersCubit>().load(),
              );
            }
            final used = state.reminders.map((r) => r.categoryId).toSet();
            // One-tap suggestions from the dashboard; hidden actions are skipped.
            final suggestions = [
              for (final (:categoryId, :hour, :minute) in context.select(
                (AppGateCubit g) => g.state.config.reminderSuggestions,
              ))
                if (!used.contains(categoryId) &&
                    state.categoryOf(categoryId) != null)
                  (state.categoryOf(categoryId)!, hour, minute),
            ];

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, navBarClearance),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('reminders_title'),
                            style: AppTextStyles.title.copyWith(
                              color: c.text,
                              fontSize: 26,
                            ),
                          ),
                          Text(
                            context.tr('reminders_subtitle'),
                            style: AppTextStyles.caption.copyWith(
                              color: c.textMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Tooltip(
                      message: context.tr('add_reminder'),
                      child: Material(
                        color: c.primary,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => _edit(context, state),
                          child: SizedBox.square(
                            dimension: 48,
                            child: Icon(Icons.add_rounded, color: c.onPrimary),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FeatureGate(
                  feature: (f) => f.adhkar,
                  child: const Padding(
                    padding: EdgeInsets.only(bottom: 22),
                    child: _AdhkarRemindersCard(),
                  ),
                ),
                if (state.reminders.isEmpty)
                  MessageView(
                    icon: Icons.notifications_none_rounded,
                    title: context.tr('no_reminders'),
                    body: context.tr('no_reminders_body'),
                  )
                else ...[
                  Text(
                    context.tr('your_reminders'),
                    style: AppTextStyles.label.copyWith(
                      color: c.text,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final r in state.reminders)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ReminderTile(
                        reminder: r,
                        category: state.categoryOf(r.categoryId),
                        onTap: () => _edit(context, state, r),
                        onToggle: (v) =>
                            context.read<RemindersCubit>().setEnabled(r, v),
                        onDelete: () =>
                            context.read<RemindersCubit>().delete(r.id!),
                      ),
                    ),
                ],
                if (suggestions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    context.tr('suggestions'),
                    style: AppTextStyles.label.copyWith(
                      color: c.text,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (cat, h, m) in suggestions)
                        ActionChip(
                          avatar: Icon(
                            Icons.add_rounded,
                            size: 18,
                            color: c.primary,
                          ),
                          label: Text(
                            '${cat.moment.of(context.lang)} · '
                            '${context.clock(h, m)}',
                          ),
                          onPressed: () => _addSuggestion(context, cat, h, m),
                          labelStyle: AppTextStyles.caption.copyWith(
                            fontSize: 13,
                            color: c.text,
                          ),
                          backgroundColor: c.surface,
                          side: BorderSide(color: c.borderStrong),
                          shape: const StadiumBorder(),
                        ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({
    required this.reminder,
    required this.category,
    required this.onTap,
    required this.onToggle,
    required this.onDelete,
  });

  final Reminder reminder;
  final IntentionCategory? category;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final subtitle = category == null
        ? context.tr('daily')
        : '${context.tr('n_intentions', {'n': category!.intentions.length})} · ${context.tr('daily')}';

    return Dismissible(
      key: ValueKey(reminder.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: c.danger,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(
              children: [
                SizedBox(
                  width: 72,
                  child: Text(
                    context.clock(reminder.hour, reminder.minute),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.headline.copyWith(
                      color: reminder.enabled ? c.primary : c.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reminder.title,
                        style: AppTextStyles.label.copyWith(color: c.text),
                      ),
                      Text(
                        subtitle,
                        style: AppTextStyles.caption.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(value: reminder.enabled, onChanged: onToggle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the reminder settings of every wird.
class _AdhkarRemindersCard extends StatelessWidget {
  const _AdhkarRemindersCard();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return TapCard(
      onTap: () => AdhkarRemindersSheet.show(context),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          SizedBox(
            width: 34 + 18.0 * (AdhkarPeriod.values.length - 1),
            height: 40,
            child: Stack(
              children: [
                for (final (i, p) in AdhkarPeriod.values.indexed)
                  PositionedDirectional(
                    start: 18.0 * i,
                    child: _Dot(p.icon, context.tone(p.tone)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('adhkar_reminders'),
                  style: AppTextStyles.label.copyWith(color: c.text),
                ),
                Text(
                  context.tr('adhkar_reminders_card'),
                  style: AppTextStyles.caption.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: c.textMuted),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.icon, this.tone);
  final IconData icon;
  final TonePair tone;

  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    margin: const EdgeInsets.only(top: 3),
    decoration: BoxDecoration(
      color: tone.background,
      shape: BoxShape.circle,
      border: Border.all(color: context.colors.surface, width: 2),
    ),
    child: Icon(icon, size: 17, color: tone.foreground),
  );
}
