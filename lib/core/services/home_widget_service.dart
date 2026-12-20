import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';

import '../utils/log.dart';

/// What the Android home widget shows for one part of the day.
class WidgetSlot {
  const WidgetSlot({
    required this.categoryId,
    required this.moment,
    required this.intentions,
  });

  /// Matches `IntentionPicker.categoryIdForTime`, which the native provider
  /// mirrors to pick a slot without the app running.
  final String categoryId;
  final String moment;
  final List<String> intentions;
}

/// A tap on the home widget.
sealed class WidgetLaunch {
  const WidgetLaunch();

  /// Reads `niyyah://intention/<category>` and `niyyah://adhkar/<period>`.
  static WidgetLaunch? parse(Uri uri) {
    final id = uri.pathSegments.firstOrNull;
    if (id == null || id.isEmpty) return null;
    return switch (uri.host) {
      'intention' => IntentionLaunch(id),
      'adhkar' => WirdLaunch(id),
      _ => null,
    };
  }
}

final class IntentionLaunch extends WidgetLaunch {
  const IntentionLaunch(this.categoryId);
  final String categoryId;
}

/// [period] is an `AdhkarPeriod` name, checked by the caller.
final class WirdLaunch extends WidgetLaunch {
  const WirdLaunch(this.period);
  final String period;
}

/// Feeds the Android widget. The widget computes the Hijri date and picks
/// the slot and wird by itself; the app only saves the texts.
/// What became of a request to put a widget on the home screen.
enum PinOutcome {
  /// The widget is on the home screen.
  placed,

  /// The prompt was dismissed.
  cancelled,

  /// The launcher refused, with or without a prompt: add it by hand.
  blocked,
}

/// The app's home screen widgets.
enum HomeWidgetKind {
  /// The intention of the hour, with the wird button.
  intention('NiyyahWidgetProvider'),

  /// The salawat counter.
  salawat('SalawatWidgetProvider');

  const HomeWidgetKind(this.androidName);
  final String androidName;
  String get qualifiedName => 'com.devix.neyyah.$androidName';
}

class HomeWidgetService {
  /// Only Android has a home widget for now.
  bool get isSupported => defaultTargetPlatform == TargetPlatform.android;

  Future<void> saveSlots({
    required String languageCode,
    required List<WidgetSlot> slots,
    required Map<String, String> wirdTitles,
  }) async {
    if (!isSupported) return;
    try {
      await HomeWidget.saveWidgetData<String>('lang', languageCode);
      for (final MapEntry(:key, :value) in wirdTitles.entries) {
        await HomeWidget.saveWidgetData<String>('wird_$key', value);
      }
      for (final s in slots) {
        await HomeWidget.saveWidgetData<String>(
          'slot_${s.categoryId}_moment',
          s.moment,
        );
        await HomeWidget.saveWidgetData<String>(
          'slot_${s.categoryId}_intentions',
          s.intentions.join('\n'),
        );
      }
      await refresh(HomeWidgetKind.intention);
    } catch (e) {
      Log.w('Widget update skipped: $e');
    }
  }

  /// Texts of the salawat widget; its count is read from the app's own
  /// preferences by the widget itself.
  Future<void> saveSalawatTexts(Map<String, String> texts) async {
    if (!isSupported) return;
    try {
      for (final MapEntry(:key, :value) in texts.entries) {
        await HomeWidget.saveWidgetData<String>('salawat_$key', value);
      }
      await refresh(HomeWidgetKind.salawat);
    } catch (e) {
      Log.w('Salawat widget update skipped: $e');
    }
  }

  /// Redraws [kind] on the home screen, e.g. after its data changed.
  Future<void> refresh(HomeWidgetKind kind) async {
    if (!isSupported) return;
    try {
      await HomeWidget.updateWidget(
        androidName: kind.androidName,
        qualifiedAndroidName: kind.qualifiedName,
      );
    } catch (e) {
      Log.w('Widget ${kind.name} not refreshed: $e');
    }
  }

  Future<bool> canPin() async {
    if (!isSupported) return false;
    try {
      return await HomeWidget.isRequestPinWidgetSupported() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Asks the launcher to place [kind] and reports whether it did.
  ///
  /// Android never says: some launchers (ColorOS, MIUI, OriginOS) show the
  /// "Add" prompt and then drop the widget, or show nothing at all when the
  /// app may not add to the home screen. So the widgets on the home screen
  /// are counted before and after.
  Future<PinOutcome> pin(
    HomeWidgetKind kind, {
    Duration promptWait = const Duration(seconds: 2),
    Duration settleDelay = const Duration(milliseconds: 600),
  }) async {
    final before = await placedCount(kind);
    final done = Completer<PinOutcome>();
    var prompted = false;
    var left = false;

    Future<void> finish({required bool leftApp}) async {
      if (done.isCompleted) return;
      await Future<void>.delayed(settleDelay);
      final placed = await placedCount(kind) > before;
      if (done.isCompleted) return;
      done.complete(
        placed
            ? PinOutcome.placed
            : leftApp
            ? PinOutcome.blocked
            : PinOutcome.cancelled,
      );
    }

    final lifecycle = AppLifecycleListener(
      onInactive: () => prompted = true,
      onHide: () => left = true,
      onResume: () => finish(leftApp: left),
    );
    // No prompt at all: the launcher refused without a word.
    final silence = Timer(promptWait, () {
      if (!prompted) finish(leftApp: true);
    });
    try {
      await HomeWidget.requestPinWidget(
        androidName: kind.androidName,
        qualifiedAndroidName: kind.qualifiedName,
      );
    } catch (e) {
      Log.w('Widget ${kind.name} pin failed: $e');
      if (!done.isCompleted) done.complete(PinOutcome.blocked);
    }
    try {
      return await done.future;
    } finally {
      silence.cancel();
      lifecycle.dispose();
    }
  }

  /// How many [kind] widgets are on the home screen now.
  Future<int> placedCount(HomeWidgetKind kind) async {
    try {
      final all = await HomeWidget.getInstalledWidgets();
      // The plugin gives the short name, ".SalawatWidgetProvider".
      return all
          .where((w) => w.androidClassName?.split('.').last == kind.androidName)
          .length;
    } catch (e) {
      Log.w('Widgets not counted: $e');
      return 0;
    }
  }

  /// Taps on the widget, including the tap that launched the app.
  Stream<WidgetLaunch> get launches => !isSupported
      ? const Stream.empty()
      : HomeWidget.launches<WidgetLaunch>(WidgetLaunch.parse);
}
