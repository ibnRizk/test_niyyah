import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/time_wheel.dart';
import '../../intentions/domain/entities/intention.dart';
import '../../intentions/presentation/widgets/category_picker.dart';
import '../domain/reminder.dart';

/// Adds or edits a reminder: time, linked action and an optional title.
class ReminderEditorSheet extends StatefulWidget {
  const ReminderEditorSheet({
    super.key,
    required this.categories,
    this.initial,
  });

  final List<IntentionCategory> categories;
  final Reminder? initial;

  static Future<Reminder?> show(
    BuildContext context, {
    required List<IntentionCategory> categories,
    Reminder? initial,
  }) => showAppSheet<Reminder>(
    context,
    (_) => ReminderEditorSheet(categories: categories, initial: initial),
  );

  @override
  State<ReminderEditorSheet> createState() => _ReminderEditorSheetState();
}

class _ReminderEditorSheetState extends State<ReminderEditorSheet> {
  late int _hour = widget.initial?.hour ?? 8;
  late int _minute = widget.initial?.minute ?? 0;
  late String? _categoryId =
      widget.initial?.categoryId ?? widget.categories.firstOrNull?.id;
  late final _title = TextEditingController(text: widget.initial?.title ?? '');

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  IntentionCategory? get _category =>
      widget.categories.where((c) => c.id == _categoryId).firstOrNull;

  void _save() {
    final lang = context.lang;
    final category = _category;
    final typed = _title.text.trim();
    final title = typed.isNotEmpty
        ? typed
        : category?.moment.of(lang) ?? context.tr('renew_intention');
    final body = category == null
        ? context.tr('reminder_default_body')
        : context.tr('reminder_body', {
            'n': category.intentions.length,
            'action': category.moment.of(lang),
          });
    Navigator.of(context).pop(
      (widget.initial ??
              const Reminder(title: '', body: '', hour: 0, minute: 0))
          .copyWith(
            title: title,
            body: body,
            hour: _hour,
            minute: _minute,
            categoryId: category?.id,
            enabled: true,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppSheet(
      title: context.tr(
        widget.initial == null ? 'add_reminder' : 'edit_reminder',
      ),
      subtitle: context.tr('reminders_subtitle'),
      footer: PrimaryButton(
        label: context.tr('save'),
        icon: Icons.check_rounded,
        onPressed: _save,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetLabel(context.tr('reminder_time')),
          TimeWheel(
            hour: _hour,
            minute: _minute,
            onChanged: (h, m) => setState(() {
              _hour = h;
              _minute = m;
            }),
          ),
          const SizedBox(height: 20),
          SheetLabel(context.tr('reminder_for_action')),
          CategoryPicker(
            categories: widget.categories,
            selectedId: _categoryId,
            useMoment: true,
            onSelected: (id) => setState(() => _categoryId = id),
          ),
          const SizedBox(height: 20),
          SheetLabel(context.tr('reminder_title_optional')),
          TextField(
            controller: _title,
            maxLength: 60,
            textInputAction: TextInputAction.done,
            style: AppTextStyles.body.copyWith(
              color: context.colors.text,
              fontSize: 15,
            ),
            decoration: InputDecoration(
              hintText: _category?.moment.of(context.lang),
              counterText: '',
            ),
          ),
        ],
      ),
    );
  }
}
