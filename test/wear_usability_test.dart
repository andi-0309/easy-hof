import 'package:easy_hof/nordic.dart';
import 'package:easy_hof/wear_companion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'nordic_release_test.dart' show screenshot;

Future<void> rotate(WidgetTester tester, double delta) async {
  tester.binding.channelBuffers.push(
    'io.github.andi_0309.easyhof/rotary',
    const StandardMethodCodec().encodeMethodCall(MethodCall('scroll', delta)),
    (_) {},
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    for (final family in ['Inter', 'Manrope']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$family.ttf'))).load();
    }
  });

  final key = GlobalKey();

  Future<void> watch(
    WidgetTester tester, {
    Map<String, dynamic> data = const {},
    String language = 'en',
    double diameter = 160,
    double scale = 1,
    Future<void> Function(String, int, double?)? onStart,
    VoidCallback? onStop,
    VoidCallback? onStopPulse,
  }) async {
    tester.view.physicalSize = Size.square(diameter);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: nordicTheme(Brightness.dark, wear: true),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: NordicBackdrop(oled: true, child: child!),
          ),
          home: WearCompanion(
            language: language,
            data: data,
            busy: false,
            onStartCold: onStart ?? (_, _, _) async {},
            onStopCold: onStop ?? () {},
            onStartPulse: () {},
            onStopPulse: onStopPulse ?? () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final target = find.text(label);
    expect(target.hitTestable(), findsOneWidget);
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Map<String, dynamic> locked({String id = 'a', bool? rotary = false}) => {
    'hasRotary': ?rotary,
    'active': {'id': id, 'kind': 'bath', 'durationMs': 36000},
  };

  Offset lockCenter(WidgetTester tester) =>
      tester.getCenter(find.byIcon(Icons.lock_rounded));

  testWidgets(
    'a crownless watch requires a three-second hold and a separate stop tap',
    (tester) async {
      var stops = 0;
      await watch(tester, data: locked(), onStop: () => stops++);
      expect(find.text('Hold 3 sec'), findsOneWidget);
      final lock = find.bySemanticsLabel('Water lock');
      expect(
        tester.getSemantics(lock).hint,
        'Hold the lock for 3 seconds to unlock',
      );
      final finger = await tester.startGesture(lockCenter(tester));
      await tester.pump(const Duration(milliseconds: 1500));
      expect(tester.getSemantics(lock).value, '50%');
      await screenshot(tester, key, 'wear-lock-hold');
      await tester.pump(const Duration(milliseconds: 1499));
      expect(find.text('Finish'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('Finish').hitTestable(), findsNothing);
      await finger.moveTo(tester.getCenter(find.text('Finish')));
      await finger.up();
      await tester.pumpAndSettle();
      expect(stops, 0);
      expect(find.text('Finish').hitTestable(), findsOneWidget);
      await tester.tap(find.byIcon(Icons.lock_outline_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Finish'), findsNothing);
      await rotate(tester, 240);
      await tap(tester, 'Finish');
      expect(stops, 1);
    },
  );

  testWidgets(
    'wet touches, dragging, cancellation and multiple contacts never unlock',
    (tester) async {
      await watch(tester, data: locked(), language: 'de', diameter: 192);
      final center = lockCenter(tester);
      expect(find.text('3 s halten'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Wassersperre')).hint,
        'Schloss zum Entsperren 3 Sekunden gedrückt halten',
      );
      final outside = await tester.startGesture(center - const Offset(0, 60));
      await outside.moveTo(center);
      await tester.pump(const Duration(seconds: 4));
      await outside.up();
      final short = await tester.startGesture(center);
      await tester.pump(const Duration(milliseconds: 2900));
      await short.up();
      final move = await tester.startGesture(center);
      await move.moveBy(const Offset(12, 0));
      await move.moveTo(center);
      await tester.pump(const Duration(seconds: 4));
      await move.up();
      final one = await tester.startGesture(center);
      await tester.pump(const Duration(seconds: 2));
      final two = await tester.startGesture(const Offset(15, 15));
      await two.up();
      await tester.pump(const Duration(seconds: 4));
      await one.up();
      final cancelled = await tester.startGesture(center);
      await tester.pump(const Duration(seconds: 1));
      await cancelled.cancel();
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Beenden'), findsNothing);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Wassersperre')).value,
        '0%',
      );
    },
  );

  testWidgets(
    'background, dialog and session changes invalidate a pending hold',
    (tester) async {
      await watch(tester, data: locked());
      final center = lockCenter(tester);
      final finger = await tester.startGesture(center);
      await tester.pump(const Duration(seconds: 2));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 4));
      await finger.up();
      expect(find.text('Finish'), findsNothing);
      final covered = await tester.startGesture(center);
      await tester.pump(const Duration(seconds: 2));
      final context = tester.element(find.byType(WearCompanion));
      showDialog<void>(
        context: context,
        builder: (_) => const Dialog(child: Text('Dialog')),
      );
      await tester.pumpAndSettle();
      if (context.mounted) Navigator.of(context).pop();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await covered.up();
      expect(find.text('Finish'), findsNothing);
      final changed = await tester.startGesture(center);
      await tester.pump(const Duration(seconds: 2));
      await watch(tester, data: locked(id: 'other'));
      await tester.pump(const Duration(seconds: 4));
      await changed.up();
      expect(find.text('Finish'), findsNothing);
    },
  );

  testWidgets(
    'rotary devices and unknown capabilities keep crown-only protection',
    (tester) async {
      for (final rotary in [true, null]) {
        await watch(tester, data: locked(rotary: rotary));
        expect(find.text('Turn crown'), findsOneWidget);
        final finger = await tester.startGesture(lockCenter(tester));
        await tester.pump(const Duration(seconds: 4));
        await finger.up();
        expect(find.text('Finish'), findsNothing);
      }
      await rotate(tester, 240);
      expect(find.text('Finish').hitTestable(), findsOneWidget);
    },
  );

  testWidgets('a partial touch cannot be added to crown movement', (
    tester,
  ) async {
    await watch(tester, data: locked());
    final finger = await tester.startGesture(lockCenter(tester));
    await tester.pump(const Duration(seconds: 2));
    await rotate(tester, 120);
    await finger.up();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Water lock')).value,
      '50%',
    );
    await rotate(tester, 120);
    expect(find.text('Finish').hitTestable(), findsOneWidget);
  });

  testWidgets('a changed capability cancels a hold without hiding the lock', (
    tester,
  ) async {
    await watch(tester, data: locked());
    final finger = await tester.startGesture(lockCenter(tester));
    await tester.pump(const Duration(seconds: 2));
    await watch(tester, data: locked(rotary: true));
    await tester.pump(const Duration(seconds: 2));
    await finger.up();
    expect(find.text('Turn crown'), findsOneWidget);
    expect(find.text('Finish'), findsNothing);
  });

  testWidgets(
    'small watch offers a target-free bath and no temperature by default',
    (tester) async {
      final starts = <(String, int, double?)>[];
      await watch(
        tester,
        onStart: (kind, goal, temp) async => starts.add((kind, goal, temp)),
      );
      await screenshot(tester, key, 'wear-tiny-home');
      await tap(tester, 'Ice bath');
      expect(find.text('None'), findsOneWidget);
      expect(find.text('Never bathe alone'), findsOneWidget);
      await screenshot(tester, key, 'wear-tiny-bath');
      await tap(tester, '+');
      expect(find.text('0:30'), findsOneWidget);
      await tap(tester, '−');
      await tap(tester, 'Next');
      expect(find.text('No breath holds'), findsOneWidget);
      await screenshot(tester, key, 'wear-tiny-temperature');
      await tap(tester, 'Start');
      expect(starts.single, ('bath', 0, null));
      await tap(tester, 'Temperature');
      await tap(tester, 'Start');
      expect(starts.last, ('bath', 0, 5.0));
      await tap(tester, 'Temperature');
      await tap(tester, 'Start');
      expect(starts.last, ('bath', 0, null));
    },
  );

  testWidgets('back steps preserve choices and switching kind resets them', (
    tester,
  ) async {
    final starts = <(String, int, double?)>[];
    await watch(
      tester,
      diameter: 192,
      language: 'de',
      onStart: (kind, goal, temp) async => starts.add((kind, goal, temp)),
    );
    await tap(tester, 'Dusche');
    expect(find.text('0:30'), findsOneWidget);
    await tap(tester, '+');
    await tap(tester, 'Zielzeit');
    expect(find.text('Ohne'), findsOneWidget);
    await tap(tester, 'Zielzeit');
    await tap(tester, 'Weiter');
    expect(find.text('Ohne'), findsOneWidget);
    expect(find.text('Dusche · 1:00'), findsOneWidget);
    await screenshot(tester, key, 'wear-skip-temperature');
    await tap(tester, '+');
    expect(find.text('5 °C'), findsOneWidget);
    await tap(tester, '−');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('1:00'), findsOneWidget);
    await tap(tester, 'Weiter');
    await tap(tester, 'Starten');
    expect(starts.single, ('shower', 60, 4.0));
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
    }
    await tap(tester, 'Eisbad');
    await tap(tester, 'Weiter');
    await tap(tester, 'Starten');
    expect(starts.last, ('bath', 0, null));
  });

  testWidgets(
    'lock guards stop, expires partial rotations and can be rearmed',
    (tester) async {
      var finishes = 0;
      Future<void> active(String id, int elapsed) => watch(
        tester,
        onStop: () => finishes++,
        data: {
          'active': {
            'id': id,
            'kind': 'shower',
            'durationMs': elapsed,
            'goalSeconds': 30,
            'hrStatus': 'denied',
          },
        },
      );
      await active('a', 15000);
      expect(find.text('Target 0:30'), findsOneWidget);
      expect(find.text('Pulse off'), findsOneWidget);
      expect(find.text('Turn crown'), findsOneWidget);
      expect(find.bySemanticsLabel('Water lock'), findsOneWidget);
      await screenshot(tester, key, 'wear-tiny-target');
      await rotate(tester, 120);
      await tester.pump(const Duration(seconds: 4));
      await rotate(tester, 120);
      expect(find.text('Finish'), findsNothing);
      await active('a', 31000);
      expect(find.text('Target reached'), findsOneWidget);
      await rotate(tester, -120);
      expect(find.text('Finish').hitTestable(), findsOneWidget);
      await screenshot(tester, key, 'wear-tiny-reached');
      await tester.tap(find.byIcon(Icons.lock_outline_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Finish'), findsNothing);
      await rotate(tester, 240);
      await active('b', 500);
      expect(find.text('Finish'), findsNothing);
      await rotate(tester, 240);
      await tap(tester, 'Finish');
      expect(finishes, 1);
    },
  );

  testWidgets(
    'phone requests distinguish breathing, waiting and cold pulse control',
    (tester) async {
      var stops = 0, stoppedPulses = 0;
      final request = <String, dynamic>{
        'id': 'r',
        'sentAt': DateTime.now().millisecondsSinceEpoch,
        'kind': 'bath',
      };
      await watch(tester, data: {'breathingRequest': request});
      expect(find.text('Share pulse'), findsOneWidget);
      expect(find.text('Training on phone'), findsOneWidget);
      expect(find.text('Shower'), findsNothing);
      await watch(
        tester,
        data: {
          'breathingRequest': {...request, 'sentAt': 1},
        },
      );
      expect(find.text('Shower'), findsOneWidget);
      await watch(
        tester,
        data: {
          'breathingRequest': {...request, 'ended': true},
        },
      );
      expect(find.text('Breathe'), findsOneWidget);
      await watch(
        tester,
        data: {
          'watchPulse': {'waiting': true},
        },
      );
      expect(find.text('Start on phone'), findsOneWidget);
      await screenshot(tester, key, 'wear-tiny-waiting');
      await watch(
        tester,
        data: {
          'breathingRequest': {...request, 'kind': 'breathing', 'paused': true},
          'watchPulse': {
            'id': 'r',
            'kind': 'breathing',
            'bpm': 76,
            'durationMs': 65000,
          },
        },
      );
      expect(find.text('Paused on phone'), findsOneWidget);
      expect(find.text('76 bpm'), findsOneWidget);
      expect(find.text('1:05'), findsOneWidget);
      await screenshot(tester, key, 'wear-tiny-pulse');
      await watch(
        tester,
        data: {
          'breathingRequest': request,
          'watchPulse': {'id': 'r', 'kind': 'bath', 'hrStatus': 'busy'},
        },
        onStop: () => stops++,
        onStopPulse: () => stoppedPulses++,
      );
      expect(find.text('Sensor busy'), findsOneWidget);
      expect(find.text('Stop pulse'), findsNothing);
      await rotate(tester, 240);
      await tap(tester, 'Stop pulse');
      expect(stops, 0);
      expect(stoppedPulses, 1);
    },
  );

  testWidgets('larger text and long dialogs stay reachable with the crown', (
    tester,
  ) async {
    await watch(tester, diameter: 176, scale: 2);
    await screenshot(tester, key, 'wear-large-text-home');
    await tap(tester, 'Shower');
    await rotate(tester, 500);
    await tap(tester, 'Next');
    await rotate(tester, 500);
    await screenshot(tester, key, 'wear-large-text-temperature');
    await tap(tester, 'Start');
    final result = showDialog<bool>(
      context: tester.element(find.byType(WearCompanion)),
      builder: (_) => const WearConfirmation(
        title: 'Cold training',
        message: 'A longer message can be read in full even on a small watch.',
        back: 'Back',
        accept: 'Continue',
      ),
    );
    await tester.pumpAndSettle();
    await rotate(tester, 2000);
    await tap(tester, 'Back');
    expect(await result, isFalse);
  });

  testWidgets(
    'a phone session arriving during setup prevents a duplicate cold start',
    (tester) async {
      await watch(tester, diameter: 240, language: 'de', scale: 1.25);
      await screenshot(tester, key, 'wear-wide-home');
      await tap(tester, 'Dusche');
      await tap(tester, 'Weiter');
      await screenshot(tester, key, 'wear-wide-temperature');
      await watch(
        tester,
        diameter: 240,
        language: 'de',
        scale: 1.25,
        data: {
          'breathingRequest': {
            'id': 'breath',
            'kind': 'breathing',
            'sentAt': DateTime.now().millisecondsSinceEpoch,
          },
        },
      );
      expect(find.text('Starten'), findsNothing);
      expect(find.text('Atmen').hitTestable(), findsOneWidget);
      await screenshot(tester, key, 'wear-wide-request');
    },
  );
}
