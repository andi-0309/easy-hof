import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:easy_hof/breathing.dart';
import 'package:easy_hof/breathing_view.dart';
import 'package:easy_hof/main.dart';
import 'package:easy_hof/nordic.dart';
import 'package:easy_hof/platform.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('manual transitions work once and only in the correct phase', () {
    final session = BreathingSession(rounds: 1, breaths: 2)
      ..start()
      ..advance(7000)
      ..startHold()
      ..exhale()
      ..advance(-100);
    expect(session.phase, BreathPhase.exhale);
    expect(session.totalMs, 7000);
    session
      ..advance(6000)
      ..startHold()
      ..advance(4300)
      ..startHold();
    expect(session.phase, BreathPhase.retention);
    expect(session.phaseMs, 4300);
    session
      ..breatheAgain()
      ..advance(1200)
      ..breatheAgain()
      ..exhale()
      ..advance(1400)
      ..exhale();
    expect(session.phase, BreathPhase.rest);
    expect(session.phaseMs, 1400);
    expect(session.retentions, [4300]);
    session.advance(3700);
    expect(session.phase, BreathPhase.done);
    expect(session.totalMs, 13000 + 4300 + 1200 + 5000);
  });

  test(
    'interrupted holds restart the round without recording a partial hold',
    () {
      for (final elapsed in [14000, 24000]) {
        final session = BreathingSession(breaths: 2)
          ..start()
          ..advance(elapsed)
          ..paused = true;
        expect(session.restartsRound, isTrue);
        session
          ..advance(90000)
          ..startHold()
          ..breatheAgain()
          ..resume();
        expect(session.totalMs, elapsed);
        expect(session.phase, BreathPhase.countdown);
        expect(session.phaseMs, 0);
        expect(session.retentions, isEmpty);
        session.advance(3000);
        expect(session.breath, 1);
        expect(session.round, 1);
        expect(session.phase, BreathPhase.inhale);
      }
    },
  );

  test('resume prepares the current breath but releases a recovery breath', () {
    final session = BreathingSession(breaths: 2)
      ..start()
      ..advance(9500)
      ..paused = true;
    session.resume();
    expect(session.phase, BreathPhase.countdown);
    expect(session.breath, 2);
    session
      ..advance(17000)
      ..breatheAgain()
      ..advance(3000)
      ..paused = true;
    session
      ..exhale()
      ..advance(4000);
    expect(session.phase, BreathPhase.recovery);
    session.resume();
    expect(session.phase, BreathPhase.rest);
    expect(session.phaseMs, 0);
    expect(session.retentions, [5000]);
    session.advance(5000);
    expect(session.round, 2);
  });

  Widget page(
    BreathingSession session, {
    String language = 'de',
    bool reduceMotion = false,
    GlobalKey? capture,
  }) => RepaintBoundary(
    key: capture,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: nordicTheme(Brightness.light),
      darkTheme: nordicTheme(Brightness.dark),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: NordicBackdrop(child: child!),
      ),
      home: BreathingPage(
        session: session,
        language: language,
        voice: true,
        onToggleVoice: () {},
        onTogglePause: () =>
            session.paused ? session.resume() : session.paused = true,
        onFinish: () {},
        onBreatheAgain: session.breatheAgain,
        onStartHold: session.startHold,
        onExhale: session.exhale,
        onRetry: () {},
      ),
    ),
  );

  testWidgets('hide the hold clock across rounds and still breathe by touch', (
    tester,
  ) async {
    final session = BreathingSession(breaths: 1, rounds: 2)
      ..start()
      ..advance(6500);
    Future<void> update() async {
      await tester.pumpWidget(page(session));
      await tester.pumpAndSettle();
    }

    await update();
    await tester.tap(find.text('Atempause starten'));
    session.advance(65000);
    await update();
    expect(find.text('1:05'), findsOneWidget);
    await tester.tap(find.text('Zeit ausblenden'));
    await tester.pumpAndSettle();
    expect(find.text('1:05'), findsNothing);
    expect(session.phase, BreathPhase.retention);
    await tester.tap(find.text('Atempause'));
    await update();
    expect(session.phase, BreathPhase.recovery);
    expect(find.text('15'), findsOneWidget);
    await tester.tap(find.text('Jetzt ausatmen'));
    session.advance(16000);
    await update();
    expect(session.round, 2);
    expect(session.phase, BreathPhase.retention);
    expect(find.text('Zeit anzeigen'), findsOneWidget);
    expect(find.byKey(const Key('breathing-counter')), findsNothing);
    await tester.tap(find.text('Ich atme wieder'));
    expect(session.retentions, [65000, 2000]);
  });

  testWidgets(
    'early hold, pause, clean restart, save failure, retry and confirmed discard',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var elapsed = 0;
      final saves = <Map<String, dynamic>>[];
      final cues = <String>[];
      final screen = <bool>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(Device.channel, (call) async {
            final args = call.arguments as Map?;
            switch (call.method) {
              case 'settings':
                return jsonEncode({
                  'language': 'en',
                  'rounds': 2,
                  'breaths': 10,
                  'pace': 4,
                });
              case 'snapshot':
                return jsonEncode({'sessions': []});
              case 'keepScreen':
                screen.add(args!['enabled'] as bool);
              case 'playCue':
                cues.add(args!['cue'] as String);
              case 'saveSession':
                saves.add(
                  jsonDecode(args!['json'] as String) as Map<String, dynamic>,
                );
                throw PlatformException(code: 'disk-full');
            }
            return null;
          });

      // Pump finite frames while the exercise's periodic ticker is active.
      Future<void> render() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump(const Duration(milliseconds: 350));
      }

      Future<void> tap(String text) async {
        await tester.tap(find.text(text).last);
        await render();
      }

      Future<void> advance(int milliseconds) async {
        // Keep ticks below the UI-stall threshold.
        while (milliseconds > 0) {
          final delta = milliseconds.clamp(1, 1000);
          elapsed += delta;
          milliseconds -= delta;
          await tester.pump(const Duration(milliseconds: 200));
        }
        await render();
      }

      Future<void> reachHold() async {
        // Countdown + nine breaths + the final inhale + 1s of the last exhale.
        await advance(42000);
        expect(cues.last, 'final_exhale');
        await tap('Start breath hold');
        expect(cues.last, 'retention');
        expect(find.text('Hold after exhaling'), findsOneWidget);
      }

      await tester.pumpWidget(EasyHof(elapsedMs: () => elapsed));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Start breathing'));
      await tap('Start breathing');
      await tap('Understood');
      await reachHold();
      await advance(4000);
      await tap('Pause');
      expect(find.text('I am breathing again'), findsNothing);
      elapsed += 60000;
      await tap('Resume');
      expect(cues.last, 'countdown');
      await reachHold();
      await advance(2750);
      elapsed += 75; // A tap between periodic updates still counts.
      await tap('I am breathing again');
      expect(cues.last, 'recovery');
      await advance(2000);
      await tap('Exhale now');
      expect(cues.last, 'rest');

      await tester.binding.handlePopRoute();
      await render();
      await tap('Finish');
      expect(screen.last, isFalse);
      expect(saves.single['interrupted'], isTrue);
      expect(saves.single['retentions'], [2825]);
      expect(saves.single['durationMs'], 42000 * 2 + 4000 + 2825 + 2000);
      await tap('Retry save');
      expect(saves, [saves.first, saves.first]);
      await tester.binding.handlePopRoute();
      await render();
      expect(find.byType(BreathingPage), findsOneWidget);
      await tap('Back');
      expect(find.text('Retry save'), findsOneWidget);
      await tap('Leave without saving');
      await tap('Discard');
      expect(find.byType(BreathingPage), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
    skip: isWear,
  );

  testWidgets(
    'a shower on the watch silences guidance and blocks resume until it ends',
    (tester) async {
      var shower = false;
      var stopped = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(Device.channel, (call) async {
            if (call.method == 'settings') {
              return jsonEncode({'language': 'en'});
            }
            if (call.method == 'snapshot') {
              return jsonEncode({
                'sessions': [],
                if (shower) 'active': {'kind': 'shower', 'source': 'wear'},
              });
            }
            if (call.method == 'stopSpeech') stopped = true;
            return null;
          });
      await tester.pumpWidget(EasyHof(elapsedMs: () => 0));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Start breathing'));
      await tester.tap(find.text('Start breathing'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Understood'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Settle in'), findsOneWidget);
      shower = true;
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(stopped, isTrue);
      expect(find.text('Paused'), findsOneWidget);
      expect(find.textContaining('Cold training detected'), findsOneWidget);
      expect(find.text('Finish').hitTestable(), findsOneWidget);
      expect(find.text('Resume'), findsNothing);
      shower = false;
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Paused'), findsOneWidget);
      expect(find.text('Resume').hitTestable(), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
    skip: isWear,
  );

  testWidgets('reduced motion presents a single spoken instruction', (
    tester,
  ) async {
    final session = BreathingSession()
      ..start()
      ..advance(3200);
    await tester.pumpWidget(page(session, reduceMotion: true));
    expect(find.bySemanticsLabel('Atemzug 1 von 30'), findsOneWidget);
    expect(find.bySemanticsLabel('Einatmen'), findsOneWidget);
    session.advance(3000);
    await tester.pumpWidget(page(session, reduceMotion: true));
    await tester.pump();
    expect(find.bySemanticsLabel('Ausatmen'), findsOneWidget);
    expect(find.text('Einatmen'), findsNothing);
  });

  testWidgets('guidance and actions stay accessible in portrait and landscape', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(() async {
      for (final family in ['Inter', 'Manrope']) {
        await (FontLoader(
          family,
        )..addFont(rootBundle.load('assets/fonts/$family.ttf'))).load();
      }
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    });
    final capture = GlobalKey();
    for (final (size, scale, language) in [
      (const Size(390, 844), 1.0, 'de'),
      // A 360 x 760 phone after the Android status and navigation bars.
      (const Size(360, 684), 1.0, 'de'),
      (const Size(320, 568), 2.0, 'en'),
      (const Size(568, 320), 1.0, 'de'),
      (const Size(667, 375), 1.5, 'en'),
      (const Size(360, 640), 1.0, 'en'),
    ]) {
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      final session = BreathingSession(rounds: 10, breaths: 30)
        ..start()
        ..advance(181000);
      for (final phase in [
        BreathPhase.exhale,
        BreathPhase.retention,
        BreathPhase.recovery,
      ]) {
        expect(session.phase, phase);
        await tester.pumpWidget(
          page(session, language: language, capture: capture),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SunButton).hitTestable(), findsOneWidget);
        if (size.height > size.width) {
          final counter = tester.getRect(
            find.byKey(const Key('breathing-counter')),
          );
          final primary = tester.getRect(find.byType(SunButton));
          expect(counter.bottom, lessThan(primary.top));
          if (size.height == 684 && phase == BreathPhase.retention) {
            final hide = find.text('Zeit ausblenden');
            expect(hide.hitTestable(), findsOneWidget);
            expect(tester.getRect(hide).bottom, lessThan(primary.top));
          }
        }
        expect(tester.takeException(), isNull);
        if (Platform.environment['NORDIC_SCREENSHOTS'] == '1') {
          await tester.runAsync(() async {
            final render =
                capture.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await render.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final path = Directory('build/screenshots')
              ..createSync(recursive: true);
            File(
              '${path.path}/guided-${size.width.toInt()}-${language == 'de' && size.width == 360 ? 'de-' : ''}${phase.name}.png',
            ).writeAsBytesSync(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        if (session.isFinalExhale) {
          session.advance(11000);
        } else {
          session.breatheAgain();
        }
      }
    }
  });
}
