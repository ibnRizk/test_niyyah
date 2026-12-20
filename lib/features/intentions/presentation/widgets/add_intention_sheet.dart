import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../domain/entities/intention.dart';
import 'category_picker.dart';

/// Result of [AddIntentionSheet].
typedef NewIntention = ({String categoryId, String title});

/// Lets the user write an intention and attach it to an action.
class AddIntentionSheet extends StatefulWidget {
  const AddIntentionSheet({super.key, required this.categories});

  final List<IntentionCategory> categories;

  static Future<NewIntention?> show(
    BuildContext context,
    List<IntentionCategory> categories,
  ) => showAppSheet<NewIntention>(
    context,
    (_) => AddIntentionSheet(categories: categories),
  );

  @override
  State<AddIntentionSheet> createState() => _AddIntentionSheetState();
}

class _AddIntentionSheetState extends State<AddIntentionSheet> {
  final _controller = TextEditingController();
  late String _categoryId = widget.categories.first.id;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    Navigator.of(context).pop((categoryId: _categoryId, title: title));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppSheet(
      title: context.tr('add_my_intention'),
      subtitle: context.tr('add_my_intention_hint'),
      footer: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => PrimaryButton(
          label: context.tr('save'),
          icon: Icons.check_rounded,
          onPressed: _controller.text.trim().isEmpty ? null : _submit,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetLabel(context.tr('my_intention_label')),
          TextField(
            controller: _controller,
            autofocus: true,
            maxLength: 120,
            minLines: 3,
            maxLines: 5,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            style: AppTextStyles.body.copyWith(color: c.text, fontSize: 15),
            decoration: InputDecoration(
              hintText: context.tr('my_intention_example'),
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          SheetLabel(context.tr('linked_action')),
          CategoryPicker(
            categories: widget.categories,
            selectedId: _categoryId,
            onSelected: (id) => setState(() => _categoryId = id),
          ),
        ],
      ),
    );
  }
}
