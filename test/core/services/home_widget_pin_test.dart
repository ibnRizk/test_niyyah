import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/core/services/home_widget_service.dart';

/// A launcher behind the `home_widget` channel: [onPin] runs when the app
/// asks to place a widget, and [placed] is what is on the home screen,
/// by provider class name.
class _Launcher {
  _Launcher(this.tester);
  final WidgetTester tester;
  final placed = <String>[];
  Future<void> Function()? onPin;

  void install() {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('home_widget'),
      (call) async {
        switch (call.method) {
          case 'getInstalledWidgets':
            return [
              for (final (i, name) in placed.indexed)
                // As Android gives it: `ComponentName.shortClassName`.
                {
                  'widgetId': i,
                  'androidClassName': '.$name',
                  'label': 'Niyyah',
                },
            ];
          case 'requestPinWidget':
            await onPin?.call();
            return null;
        }
        return null;
      },
    );
  }

  /// The app moves through [states], as Android reports them.
  void lifecycle(List<AppLifecycleState> states) {
    for (final s in states) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
  }
}

const _toPrompt = [AppLifecycleState.inactive];
const _back = [AppLifecycleState.resumed];
const _leave = [AppLifecycleState.hidden, AppLifecycleState.paused];
const _return = [AppLifecycleState.hidden, AppLifecycleState.inactive];

void main() {
  final service = HomeWidgetService();
  const kind = HomeWidgetKind.salawat;

  Future<PinOutcome> pin(WidgetTester tester, _Launcher launcher) async {
    launcher.install();
    final result = service.pin(kind);
    PinOutcome? outcome;
    result.then((o) => outcome = o);
    await tester.pump(const Duration(seconds: 3));
    expect(outcome, isNotNull, reason: 'pin() never settled');
    return outcome!;
  }

  testWidgets('a widget the launcher accepted and then dropped is '
      'reported as blocked', (tester) async {
    // ColorOS: "Add" is tapped, the launcher opens, nothing lands.
    final launcher = _Launcher(tester);
    launcher.onPin = () async {
      launcher.lifecycle([..._toPrompt, ..._leave]);
      launcher.lifecycle([..._return, ..._back]);
    };
    expect(await pin(tester, launcher), PinOutcome.blocked);
  });

  testWidgets('a widget that landed is reported as placed', (tester) async {
    final launcher = _Launcher(tester);
    launcher.onPin = () async {
      launcher.lifecycle(_toPrompt);
      launcher.placed.add(kind.androidName);
      launcher.lifecycle(_back);
    };
    expect(await pin(tester, launcher), PinOutcome.placed);
  });

  testWidgets('only a new widget of that kind counts', (tester) async {
    final launcher = _Launcher(tester)
      ..placed.add(kind.androidName)
      ..placed.add(HomeWidgetKind.intention.androidName);
    launcher.onPin = () async {
      launcher.placed.add(HomeWidgetKind.intention.androidName);
      launcher.lifecycle([..._toPrompt, ..._leave, ..._return, ..._back]);
    };
    expect(await pin(tester, launcher), PinOutcome.blocked);
  });

  testWidgets('a dismissed prompt is a cancel, not a failure', (tester) async {
    final launcher = _Launcher(tester);
    launcher.onPin = () async => launcher.lifecycle([..._toPrompt, ..._back]);
    expect(await pin(tester, launcher), PinOutcome.cancelled);
  });

  testWidgets('no prompt at all is reported as blocked', (tester) async {
    // MIUI and others with the home screen permission off.
    expect(await pin(tester, _Launcher(tester)), PinOutcome.blocked);
  });
}
