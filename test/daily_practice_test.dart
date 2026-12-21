import 'dart:async';
import 'dart:convert';

import 'package:easy_hof/daily_focus.dart';
import 'package:easy_hof/main.dart';
import 'package:easy_hof/platform.dart';
import 'package:easy_hof/practice_guide.dart';
import 'package:easy_hof/session_summary.dart';
import 'package:easy_hof/today.dart';
import 'package:easy_hof/training_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Device {
  Map<String, dynamic> prefs = {'language': 'en'};
  List<Map<String, dynamic>> records = [];
  final calls = <MethodCall>[];
  int reminder = -1;
  bool notifications = true;
  int revision = 0;
  bool failRefresh = false;
  bool failRefreshAfterSave = false;
  bool failCold = false, interruptKeepScreen = false;
  bool pendingWatchStop = false;
  Completer<void>? writeDelay;
  Map<String, dynamic>? active;

  Future<dynamic> handle(MethodCall call) async {
    calls.add(call);
    final args = call.arguments as Map?;
    switch (call.method) {
      case 'settings':
        if (args != null) {
          prefs = jsonDecode(args['json'] as String) as Map<String, dynamic>;
        }
        return jsonEncode(prefs);
      case 'snapshot':
        if (failRefresh) throw PlatformException(code: 'snapshot');
        return jsonEncode({
          'revision': revision,
          if (args?['revision'] != revision) 'sessions': records,
          'active': active,
        });
      case 'saveSession':
        await writeDelay?.future;
        records.add(
          jsonDecode(args!['json'] as String) as Map<String, dynamic>,
        );
        revision++;
        failRefresh = failRefreshAfterSave;
      case 'getReminder':
        return reminder;
      case 'requestNotifications':
        return notifications;
      case 'keepScreen':
        if (interruptKeepScreen && args?['enabled'] == true) {
          TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
            AppLifecycleState.paused,
          );
        }
      case 'setReminder':
        reminder = args!['minutes'] as int;
        return true;
      case 'startCold':
        active = {
          'id': 'cold-1',
          'kind': args!['kind'],
          'durationMs': 0,
          'startedAt': DateTime.now().toUtc().toIso8601String(),
          'goalSeconds': args['goalSeconds'],
          'temperature': args['temperature'],
        };
      case 'stopCold':
        if (pendingWatchStop) return null;
        if (failCold) {
          active = null;
          throw PlatformException(code: 'coldStorage');
        }
        if (active != null) records.add(active!);
        revision++;
        active = null;
    }
    return null;
  }

  Iterable<MethodCall> named(String method) =>
      calls.where((call) => call.method == method);
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Device device;
  setUp(() {
    device = _Device();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(Device.channel, device.handle);
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(Device.channel, null),
  );

  test(
    'today uses local date, only counts complete records and both cold kinds',
    () {
      final now = DateTime(2026, 1, 1, 15);
      final practice = PracticeToday.from([
        for (final kind in ['breathing', 'shower', 'bath'])
          {
            'kind': kind,
            'startedAt': DateTime(2026, 1, 1, 0, 1).toUtc().toIso8601String(),
            'durationMs': 30000,
          },
        {
          'kind': 'breathing',
          'startedAt': DateTime(2025, 12, 31, 23, 59).toUtc().toIso8601String(),
          'durationMs': 40000,
        },
        {
          'kind': 'breathing',
          'startedAt': now.toIso8601String(),
          'durationMs': 40000,
          'interrupted': true,
        },
        {
          'kind': 'bath',
          'startedAt': now.toIso8601String(),
          'durationMs': 40000,
          'deleted': true,
        },
        {'kind': 'shower', 'startedAt': 'wrong', 'durationMs': 40000},
      ], now);
      expect(practice.breathingMs, 30000);
      expect(practice.coldMs, 60000);
    },
  );

  testWidgets(
    'guide switches between all pillars and never starts training on its own',
    (tester) async {
      await tester.pumpWidget(const EasyHof());
      await tester.pumpAndSettle();
      await _tap(tester, find.text('The Wim Hof Method'));
      expect(find.byType(PracticeGuide), findsOneWidget);
      expect(find.text('30 deep breaths'), findsOneWidget);
      await _tap(tester, find.text('Focus'));
      expect(find.text('Choose an intention'), findsOneWidget);
      await _tap(tester, find.text('Cold'));
      expect(find.text('Breathe normally'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Set up cold exposure'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await _tap(tester, find.text('Set up cold exposure'));
      expect(find.text('Shower'), findsOneWidget);
      expect(device.named('startCold'), isEmpty);
      expect(device.named('keepScreen'), isEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'focus minute pauses when hidden, only an explicit confirmation stores the intention',
    (tester) async {
      await tester.pumpWidget(const EasyHof());
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Daily focus'));
      await _tap(tester, find.text('Respect my limits'));
      await _tap(tester, find.text('Start focus minute'));
      expect(find.text('1:00'), findsOneWidget);
      await tester.pump(const Duration(seconds: 9));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 70));
      expect(find.text('0:51'), findsOneWidget);
      expect(device.named('keepScreen').last.arguments, {'enabled': false});
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await _tap(tester, find.text('Resume'));
      await tester.pump(const Duration(seconds: 51));
      await tester.pumpAndSettle();
      expect(device.prefs.containsKey('intention'), isFalse);
      await _tap(tester, find.text('Set intention'));
      expect(device.prefs['intention'], 'boundaries');
      expect(device.prefs['focusDay'], localDay(DateTime.now()));
      expect(device.named('saveSession'), isEmpty);
      expect(find.text('Respect my limits'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const EasyHof());
      await tester.pumpAndSettle();
      expect(find.text('Respect my limits'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      device.prefs['focusDay'] = '2020-12-01';
      await tester.pumpWidget(const EasyHof());
      await tester.pumpAndSettle();
      expect(find.text('Respect my limits'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'cold timer records only measured values and returns a saved summary',
    (tester) async {
      await tester.pumpWidget(const EasyHof());
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Cold exposure'));
      await _tap(tester, find.text('Start'));
      expect(device.named('startCold'), isEmpty);
      await _tap(tester, find.text('Understood'));
      final start = device.named('startCold').single.arguments as Map;
      expect(start['temperature'], isNull);
      expect(start['goalSeconds'], 30);
      expect(start['heartRate'], isFalse);
      expect(find.text('Shower running'), findsOneWidget);
      device.active!['durationMs'] = 31000;
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Target reached'), findsOneWidget);
      await _tap(tester, find.text('Today'));
      expect(find.textContaining('Return to timer ·'), findsOneWidget);
      expect(find.text('Finish cold training first.'), findsOneWidget);
      await _tap(tester, find.text('Start breathing'));
      expect(find.text('Breathe safely'), findsNothing);
      await _tap(tester, find.textContaining('Return to timer ·'));
      await _tap(tester, find.text('Finish'));
      expect(find.byType(SessionSummary), findsOneWidget);
      expect(find.text('Session saved'), findsOneWidget);
      await _tap(tester, find.text('Done'));
      expect(find.text('Practised today · 0:31'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Practised today · 0:31'), findsOneWidget);
      expect(device.named('snapshot').last.arguments, {'revision': 1});
      await _tap(tester, find.text('Cold'));
      await _tap(tester, find.text('Ice bath'));
      expect(find.text('None'), findsOneWidget);
      await _tap(tester, find.text('Temperature'));
      await _tap(tester, find.byTooltip('Water – increase'));
      await _tap(tester, find.text('Start'));
      await _tap(tester, find.text('Understood'));
      final bath = device.named('startCold').last.arguments as Map;
      expect(bath['temperature'], 6.0);
      expect(bath['goalSeconds'], 0);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'the guide shortcut uses cold instructions during a running timer',
    (tester) async {
      device.active = {'id': 'w1', 'kind': 'shower', 'durationMs': 14500};
      await tester.pumpWidget(const EasyHof());
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Today'));
      await _tap(tester, find.byTooltip('Guide'));
      expect(find.text('Breathe normally'), findsOneWidget);
      expect(find.text('30 deep breaths'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('a watch that starts during confirmation blocks breathing', (
    tester,
  ) async {
    await tester.pumpWidget(const EasyHof());
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Start breathing'));
    device.active = {'kind': 'bath', 'durationMs': 1234};
    await _tap(tester, find.text('Understood'));
    expect(device.named('keepScreen'), isEmpty);
    expect(device.named('playCue'), isEmpty);
    expect(find.text('Start breathing'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'voice, rhythm and appearance persist, settings return to the original page',
    (tester) async {
      await tester.pumpWidget(const EasyHof());
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Breathe'));
      await _tap(tester, find.text('4 × 30'));
      await _tap(tester, find.text('4 s'));
      await _tap(tester, find.text('Voice guidance'));
      await _tap(tester, find.byIcon(Icons.tune_rounded));
      await _tap(tester, find.text('Dark'));
      expect(device.prefs['appearance'], 'dark');
      expect(device.prefs['voice'], isFalse);
      expect(device.prefs['rounds'], 4);
      expect(device.prefs['pace'], 4);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Your rhythm'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const EasyHof());
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(TodayView))).brightness,
        Brightness.dark,
      );
      expect(find.text('4 rounds · 30 breaths'), findsOneWidget);
      expect(find.text('Sound off'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('lead-in never starts if cancelled or left in background', (
    tester,
  ) async {
    await tester.pumpWidget(const EasyHof());
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Cold'));
    Future<void> startDelay() async {
      await _tap(tester, find.text('Start'));
      await _tap(tester, find.text('10-second lead-in'));
      await _tap(tester, find.text('Understood'));
      expect(find.text('Timer starts in'), findsOneWidget);
    }

    await startDelay();
    await tester.pump(const Duration(seconds: 3));
    await _tap(tester, find.text('Cancel'));
    await tester.pump(const Duration(seconds: 10));
    expect(device.named('startCold'), isEmpty);
    await startDelay();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 12));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(device.named('startCold'), isEmpty);
    await startDelay();
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(device.named('startCold'), hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'breathing never starts when leaving the app during screen wake',
    (tester) async {
      device.interruptKeepScreen = true;
      await tester.pumpWidget(const EasyHof());
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Start breathing'));
      await _tap(tester, find.text('Understood'));
      expect(device.named('keepScreen').last.arguments, {'enabled': false});
      expect(device.named('playCue'), isEmpty);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('a failed cold save ends the timer without reporting success', (
    tester,
  ) async {
    device.active = {'id': 'watch-test', 'kind': 'bath', 'durationMs': 12345};
    device.failCold = true;
    await tester.pumpWidget(const EasyHof());
    await tester.pumpAndSettle();
    expect(find.text('Ice bath running'), findsOneWidget);
    await _tap(tester, find.text('Finish'));
    expect(device.named('stopCold').single.arguments, {'id': 'watch-test'});
    expect(find.text('Ice bath running'), findsNothing);
    expect(
      find.textContaining('Could not save the whole cold session'),
      findsOneWidget,
    );
    expect(find.byType(SessionSummary), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'a completed round is saved exactly once even if reading history fails',
    (tester) async {
      device.prefs.addAll({'rounds': 1, 'breaths': 10, 'pace': 4});
      device.failRefreshAfterSave = true;
      var ms = 0;
      Future<void> advance(int seconds) async {
        for (var i = 0; i < seconds; i++) {
          ms += 1000;
          await tester.pump(const Duration(seconds: 1));
        }
      }

      await tester.pumpWidget(EasyHof(elapsedMs: () => ms));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Start breathing'));
      await tester.tap(find.text('Understood'));
      await tester.pump(const Duration(milliseconds: 500));
      await advance(50);
      await tester.tap(find.text('I am breathing again'));
      await tester.pump();
      await advance(20);
      await tester.pumpAndSettle();
      expect(device.named('saveSession'), hasLength(1));
      expect(device.records.single['retentions'], [3000]);
      expect(device.records.single['durationMs'], 70000);
      expect(device.records.single['interrupted'], isFalse);
      expect(find.byType(SessionSummary), findsOneWidget);
      expect(find.text('Retry save'), findsNothing);
      await _tap(tester, find.text('Done'));
      device.failRefresh = false;
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(device.named('saveSession'), hasLength(1));
      expect(find.text('Practised today · 1:10'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('calendar follows app language on an English phone', (
    tester,
  ) async {
    device.prefs['language'] = 'de';
    await tester.pumpWidget(const EasyHof());
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Verlauf'));
    final calendar = tester.element(find.byType(TrainingHistory));
    expect(Localizations.localeOf(calendar).languageCode, 'de');
    expect(
      MaterialLocalizations.of(calendar).firstDayOfWeekIndex,
      DateTime.monday,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a remote stop notice disappears when the watch replies', (
    tester,
  ) async {
    device.pendingWatchStop = true;
    device.active = {
      'id': 'w1',
      'kind': 'shower',
      'durationMs': 11000,
      'remote': true,
    };
    await tester.pumpWidget(const EasyHof());
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Finish'));
    expect(find.textContaining('Stop requested.'), findsOneWidget);
    device.active = null;
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.textContaining('Stop requested.'), findsNothing);
    expect(find.text('Start'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('slow save after manual finish keeps training buttons hidden', (
    tester,
  ) async {
    device.writeDelay = Completer<void>();
    await tester.pumpWidget(EasyHof(elapsedMs: () => 0));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Start breathing'));
    await _tap(tester, find.text('Understood'));
    await _tap(tester, find.text('Finish'));
    await _tap(tester, find.text('Finish').last);
    expect(find.text('Saving …'), findsOneWidget);
    expect(find.text('Resume'), findsNothing);
    expect(find.text('Retry save'), findsNothing);
    device.writeDelay!.complete();
    await tester.pumpAndSettle();
    expect(device.named('saveSession'), hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });

  for (final (label, mode) in [
    ('Spoken rhythm', 'spoken'),
    ('Phase changes only', 'phases'),
  ]) {
    testWidgets(
      '$mode cues retain explicit final exhale and recovery guidance',
      (tester) async {
        device.prefs.addAll({'rounds': 1, 'breaths': 10, 'pace': 4});
        await tester.pumpWidget(const EasyHof());
        await tester.pumpAndSettle();
        await _tap(tester, find.text('Breathe'));
        await _tap(tester, find.text('Breath sounds'));
        await _tap(tester, find.text(label));
        expect(device.prefs['rhythmAudio'], mode);
        await tester.pumpWidget(const SizedBox());
        var ms = 0;
        await tester.pumpWidget(EasyHof(elapsedMs: () => ms));
        await tester.pumpAndSettle();
        await _tap(tester, find.text('Start breathing'));
        await _tap(tester, find.text('Understood'));
        for (var i = 0; i < 50; i++) {
          ms += 1000;
          await tester.pump(const Duration(seconds: 1));
        }
        await _tap(tester, find.text('I am breathing again'));
        final cues = device
            .named('playCue')
            .map((call) => call.arguments as Map);
        expect(
          cues.map((a) => a['cue']),
          containsAllInOrder([
            'countdown',
            'final_exhale',
            'retention',
            'recovery',
          ]),
        );
        final breaths = cues.where(
          (a) => a['cue'] == 'inhale' || a['cue'] == 'exhale',
        );
        expect(breaths, hasLength(mode == 'phases' ? 0 : 19));
        expect(breaths.every((a) => a['spoken'] == true), isTrue);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  for (final allowed in [true, false]) {
    testWidgets(
      'daily reminder requests permission only after a time is chosen (allowed=$allowed)',
      (tester) async {
        device.notifications = allowed;
        await tester.pumpWidget(const EasyHof());
        await tester.pumpAndSettle();
        await _tap(tester, find.byIcon(Icons.tune_rounded));
        expect(device.named('requestNotifications'), isEmpty);
        await _tap(tester, find.text('Daily reminder'));
        expect(find.byType(TimePickerDialog), findsOneWidget);
        await _tap(tester, find.text('Cancel'));
        expect(device.named('requestNotifications'), isEmpty);
        await _tap(tester, find.text('Daily reminder'));
        await _tap(tester, find.text('OK'));
        expect(device.named('requestNotifications').length, 1);
        expect(device.reminder, allowed ? 480 : -1);
        if (allowed) {
          expect(find.textContaining('Time ·'), findsOneWidget);
          await _tap(tester, find.text('Daily reminder'));
          expect(device.reminder, -1);
          expect(device.named('requestNotifications').length, 1);
        } else {
          expect(device.named('setReminder'), isEmpty);
          expect(
            find.textContaining('Reminders need notifications.'),
            findsOneWidget,
          );
        }
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
