import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/time_wheel.dart';
import '../domain/adhkar.dart';
import 'wird_style.dart';
import 'cubit/adhkar_reminders_cubit.dart';

/// On/off and time of each wird's reminder.
class AdhkarRemindersSheet extends StatelessWidget {
  const AdhkarRemindersSheet({super.key});

  static Future<void> show(BuildContext context) => showAppSheet<void>(
    context,
    (_) => BlocProvider(
      create: (_) => sl<AdhkarRemindersCubit>()..load(),
      child: const AdhkarRemindersSheet(),
    ),
  );

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<AdhkarRemindersCubit, AdhkarRemindersState>(
        buildWhen: (a, b) => a.loading != b.loading,
        builder: (context, state) => state.loading
            ? const SizedBox(
                height: 240,
                child: Center(child: CircularProgressIndicator()),
              )
            : _Editor(initial: state.reminders),
      );
}

class _Editor extends StatefulWidget {
  const _Editor({required this.initial});
  final Map<AdhkarPeriod, AdhkarReminder> initial;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final Map<AdhkarPeriod, AdhkarReminder> _edits = {
    for (final p in AdhkarPeriod.values)
      p: widget.initial[p] ?? AdhkarReminder.defaults(p),
  };
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final cubit = context.read<AdhkarRemindersCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    AdhkarReminderNotice? worst;
    for (final r in _edits.values) {
      if (r == widget.initial[r.period] && r.title.isNotEmpty) continue;
      await cubit.save(
        r.copyWith(
          title: context.tr(r.period.notifyKey),
          body: context.tr('adhkar_notify_body'),
        ),
      );
      final notice = cubit.state.notice;
      if (notice != AdhkarReminderNotice.saved) worst = notice;
    }
    if (!mounted) return;
    final key = switch (worst) {
      AdhkarReminderNotice.failed => 'save_failed',
      AdhkarReminderNotice.permissionDenied => 'notifications_denied',
      _ => 'reminder_saved',
    };
    final text = context.tr(key);
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    title: context.tr('adhkar_reminders'),
    subtitle: context.tr('adhkar_reminders_body'),
    footer: PrimaryButton(
      label: context.tr('save'),
      icon: Icons.check_rounded,
      loading: _saving,
      onPressed: _save,
    ),
    child: Column(
      children: [
        for (final p in AdhkarPeriod.values) ...[
          _PeriodSection(
            reminder: _edits[p]!,
            onChanged: (r) => setState(() => _edits[p] = r),
          ),
          if (p != AdhkarPeriod.values.last) const SizedBox(height: 12),
        ],
      ],
    ),
  );
}

class _PeriodSection extends StatelessWidget {
  const _PeriodSection({required this.reminder, required this.onChanged});
  final AdhkarReminder reminder;
  final ValueChanged<AdhkarReminder> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tone = context.tone(reminder.period.tone);
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: reminder.enabled ? c.primary : c.border),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tone.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  reminder.period.icon,
                  color: tone.foreground,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(reminder.period.titleKey),
                      style: AppTextStyles.label.copyWith(color: c.text),
                    ),
                    Text(
                      reminder.enabled
                          ? context.tr('adhkar_daily_at', {
                              'time': context.clock(
                                reminder.hour,
                                reminder.minute,
                              ),
                            })
                          : context.tr('adhkar_reminder_off'),
                      style: AppTextStyles.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
              Switch(
                value: reminder.enabled,
                onChanged: (v) => onChanged(reminder.copyWith(enabled: v)),
              ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: reminder.enabled
                ? Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: TimeWheel(
                      hour: reminder.hour,
                      minute: reminder.minute,
                      onChanged: (h, m) =>
                          onChanged(reminder.copyWith(hour: h, minute: m)),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
