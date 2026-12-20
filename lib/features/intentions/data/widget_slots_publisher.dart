import '../../../core/error/api_result.dart';
import '../../../core/services/home_widget_service.dart';
import '../domain/repositories/intentions_repository.dart';

/// Pushes each time slot's action and intentions to the home widget, in the
/// app's language. The widget then picks a slot by itself as time passes.
class WidgetSlotsPublisher {
  WidgetSlotsPublisher(this._intentions, this._widget);

  final IntentionsRepository _intentions;
  final HomeWidgetService _widget;

  /// The ids `IntentionPicker.categoryIdForTime` can return.
  static const slotIds = ['day', 'work', 'food', 'study', 'family', 'sleep'];

  /// [wirdTitles] label the widget's wird button, keyed by period name.
  Future<void> publish({
    required String languageCode,
    required Map<String, String> wirdTitles,
  }) async {
    final result = await _intentions.getCategories();
    if (result case Success(data: final categories)) {
      final slots = [
        for (final c in categories)
          if (slotIds.contains(c.id))
            WidgetSlot(
              categoryId: c.id,
              moment: c.moment.of(languageCode),
              intentions: [
                for (final i in c.intentions)
                  if (!i.isCustom) i.title.of(languageCode),
              ],
            ),
      ];
      await _widget.saveSlots(
        languageCode: languageCode,
        slots: slots,
        wirdTitles: wirdTitles,
      );
    }
  }
}
