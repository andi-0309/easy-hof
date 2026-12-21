import 'dart:convert';

import 'package:easy_hof/cold_training.dart';
import 'package:easy_hof/main.dart';
import 'package:easy_hof/platform.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'nordic_release_test.dart' show screenshot;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'short timer windows keep a readable dial and accessible stop with live readings',
    (tester) async {
      for (final (width, height) in [
        (524.0, 180.0),
        (370.0, 204.0),
        (285.0, 260.0),
        (282.0, 390.0),
        (336.0, 444.0),
        (520.0, 474.0),
      ]) {
        for (final scale in [1.0, 2.0]) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: MediaQuery(
                  data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                  child: SizedBox(
                    width: width,
                    height: height,
                    child: ColdTimer(
                      active: const {
                        'kind': 'bath',
                        'temperature': 7.0,
                        'remote': true,
                        'durationMs': 67500,
                        'goalSeconds': 60,
                        'bpm': 76,
                      },
                      language: 'de',
                      heartStatus: '',
                      onStop: () {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final size = '$width x $height @ $scale';
          expect(tester.takeException(), isNull, reason: size);
          expect(
            find.text('Beenden').hitTestable(),
            findsOneWidget,
            reason: size,
          );
          expect(
            tester.getRect(find.text('1:07')).height,
            greaterThan(10),
            reason: size,
          );
        }
      }
    },
  );

  testWidgets(
    'phone controls remain accessible in portrait, landscape and enlarged text',
    (tester) async {
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = true);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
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
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      addTearDown(
        () => messenger.setMockMethodCallHandler(Device.channel, null),
      );
      final key = GlobalKey();

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      for (final (name, width, height, scale, dark) in [
        ('day', 390.0, 844.0, 1.0, false),
        ('evening', 390.0, 844.0, 1.0, true),
        ('pixel', 485.0, 1079.0, 1.0, false),
        ('large', 320.0, 568.0, 2.0, false),
        ('landscape', 640.0, 320.0, 1.4, true),
      ]) {
        tester.view.physicalSize = Size(width, height);
        if (name == 'pixel') {
          tester.view.padding = const FakeViewPadding(top: 62, bottom: 24);
        } else {
          tester.view.resetPadding();
        }
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        tester.platformDispatcher.platformBrightnessTestValue = dark
            ? Brightness.dark
            : Brightness.light;
        final records = <Map<String, dynamic>>[];
        Map<String, dynamic>? active;
        messenger.setMockMethodCallHandler(Device.channel, (call) async {
          switch (call.method) {
            case 'settings':
              return jsonEncode({'language': 'de'});
            case 'snapshot':
              return jsonEncode({'sessions': records, 'active': active});
            case 'startCold':
              active = {
                'id': 'cold1',
                'kind': 'shower',
                'durationMs': 18000,
                'goalSeconds': 30,
                'startedAt': DateTime.now().toUtc().toIso8601String(),
                'hrStatus': 'watch',
              };
            case 'stopCold':
              records.add(active!);
              active = null;
          }
          return null;
        });
        Future<void> capture(String label) =>
            screenshot(tester, key, 'routine-$name-$label');
        await tester.pumpWidget(
          RepaintBoundary(key: key, child: const EasyHof()),
        );
        await tester.pumpAndSettle();
        await capture('home');
        if (name == 'pixel' || name == 'day' || name == 'evening') {
          for (final label in [
            'Atmen starten',
            'Kältetraining',
            'Fokus für heute',
            'Die Wim-Hof-Methode',
          ]) {
            expect(
              find.text(label).hitTestable(),
              findsOneWidget,
              reason: name,
            );
          }
          expect(
            tester.getBottomLeft(find.text('Die Wim-Hof-Methode')).dy,
            lessThan(tester.getTopLeft(find.text('Heute')).dy),
          );
        }
        if (name == 'landscape') {
          expect(find.text('Atmen starten').hitTestable(), findsOneWidget);
        }
        await tap(find.text('Atmen starten'));
        expect(find.text('Verstanden').hitTestable(), findsOneWidget);
        await capture('safety');
        await tap(find.text('Zurück'));
        await tap(find.text('Fokus für heute'));
        await capture('focus');
        await tester.scrollUntilVisible(
          find.text('Fokusminute starten'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tap(find.text('Fokusminute starten'));
        await tester.pump(const Duration(seconds: 11));
        await tester.pumpAndSettle();
        await capture('practice');
        if (name == 'day') {
          await tester.pump(const Duration(seconds: 50));
          await tester.pumpAndSettle();
          await capture('confirm');
        }
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tap(find.text('Die Wim-Hof-Methode'));
        await capture('guide');
        await tester.drag(find.byType(ListView).last, const Offset(0, -1800));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tap(find.text('Atmen').last);
        if (height >= 510) {
          expect(find.text('Atmen starten').hitTestable(), findsOneWidget);
        }
        await capture('breath-settings');
        await tap(find.text('Kälte').last);
        if (height >= 510) {
          expect(find.text('Starten').hitTestable(), findsOneWidget);
        }
        await capture('cold');
        await tap(find.text('Manuell nachtragen'));
        await capture('manual');
        await tester.pageBack();
        await tester.pumpAndSettle();
        if (height < 510) {
          await tester.scrollUntilVisible(
            find.text('Starten'),
            160,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await tap(find.text('Starten'));
        await capture('cold-safety');
        expect(find.text('Verstanden').hitTestable(), findsOneWidget);
        await tap(find.text('Verstanden'));
        await capture('timer');
        expect(find.text('Beenden').hitTestable(), findsOneWidget);
        await tap(find.text('Beenden'));
        await capture('summary');
        await tap(find.text('Fertig'));
        await capture('after');
        await tester.pumpWidget(const SizedBox());
      }
      debugDisableShadows = true;
    },
  );
}
