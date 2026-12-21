import 'package:easy_hof/nordic.dart';
import 'package:easy_hof/training_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> session(DateTime day, String kind, {int seconds = 90}) => {
  'id': '${day.toIso8601String()}-$kind',
  'kind': kind,
  'startedAt': day.toUtc().toIso8601String(),
  'durationMs': seconds * 1000,
};

Finder dayCell(DateTime day) =>
    find.byKey(ValueKey('day-${day.year}-${day.month}-${day.day}'));

Finder filter(String kind) => find.byKey(ValueKey('history-filter-$kind'));

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> history(
  WidgetTester tester,
  List<Map<String, dynamic>> sessions, {
  bool de = false,
  bool dark = false,
  double scale = 1,
  double width = 390,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final language = de ? 'de' : 'en';
  await tester.pumpWidget(
    MaterialApp(
      theme: nordicTheme(dark ? Brightness.dark : Brightness.light),
      locale: Locale(language),
      supportedLocales: const [Locale('en'), Locale('de')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => NordicBackdrop(child: child!),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(nordicPageInset),
          child: TrainingHistory(
            sessions: sessions,
            language: language,
            onDelete: (_) async => true,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final now = DateTime.now();
  final first = DateTime(now.year, now.month - 1, 11, 12);
  final second = DateTime(first.year, first.month, 12, 12);
  final archive = DateTime(first.year - 1, first.month, 5, 12);
  final breath = {
    ...session(first, 'breathing', seconds: 750),
    'rounds': 2,
    'breaths': 30,
    'cycleSeconds': 6,
    'retentions': [45000, 62000],
    'hrSamples': [
      [0, 90],
      [5000, 82],
      [60000, 75],
      [740000, 78],
    ],
    'hrCount': 4,
    'hrSum': 325,
    'hrMin': 75,
    'hrMax': 90,
  };
  final records = [
    breath,
    session(first, 'shower', seconds: 30),
    session(second, 'shower'),
    session(archive, 'bath'),
  ];

  test('local days ignore tombstones and malformed dates across years', () {
    final days = [
      session(DateTime(2025, 12, 31, 23, 55), 'breathing'),
      session(DateTime(2026, 1, 1, 0, 5), 'bath'),
      {...session(DateTime(2026, 1, 2), 'bath'), 'deleted': true},
      {...session(DateTime(2026, 1, 2), 'shower'), 'interrupted': true},
      {...session(DateTime(2026, 1, 2), 'breathing'), 'durationMs': 0},
      {'startedAt': 12345},
      {'startedAt': 'broken'},
    ];
    expect(activeStreak(days, DateTime(2026, 1, 2)), 2);
    expect(sessionDay(days.first), DateTime(2025, 12, 31));
  });

  testWidgets(
    'history follows today and can return from an earlier filtered month',
    (tester) async {
      await history(tester, [...records, session(now, 'bath')]);
      expect(find.bySemanticsLabel(RegExp('^Today,')), findsOneWidget);
      expect(dayCell(now), findsOneWidget);
      await tap(tester, find.byTooltip('Previous month'));
      await tap(tester, filter('breathing'));
      await tap(tester, find.byTooltip('Show list'));
      await tap(tester, find.text('Current month'));
      expect(find.byTooltip('Show list'), findsOneWidget);
      expect(dayCell(now), findsOneWidget);
      expect(find.text('1 session · 1 active day'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'failed or cancelled deletion keeps the selected record available for retry',
    (tester) async {
      var attempts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: TrainingDay(
            date: first,
            sessions: [session(first, 'shower')],
            language: 'en',
            onDelete: (_) async {
              attempts++;
              if (attempts == 1) throw StateError('storage unavailable');
              return attempts == 3;
            },
          ),
        ),
      );
      await tap(tester, find.byTooltip('Delete'));
      expect(find.text('Could not delete.'), findsOneWidget);
      expect(find.text('Shower'), findsOneWidget);
      await tap(tester, find.byTooltip('Delete'));
      expect(find.text('Could not delete.'), findsNothing);
      expect(find.text('Shower'), findsOneWidget);
      await tap(tester, find.byTooltip('Delete'));
      expect(find.text('No sessions on this day.'), findsOneWidget);
      expect(attempts, 3);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a month counts active days once and filters its days and details',
    (tester) async {
      await history(tester, records);
      expect(find.text('0 sessions · 0 active days'), findsOneWidget);
      await tap(tester, find.byTooltip('Previous month'));
      expect(find.text('3 sessions · 2 active days'), findsOneWidget);
      expect(find.text('2 min'), findsOneWidget);
      expect(find.text('12 min 30 s'), findsOneWidget);
      await tap(tester, filter('breathing'));
      expect(find.text('1 session · 1 active day'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Breathing, 1 session')),
        findsOneWidget,
      );
      expect(dayCell(second), findsNothing);
      await tap(tester, dayCell(first));
      expect(find.text('Shower'), findsNothing);
      expect(
        find.text('2 rounds · 30 breaths per round · 6 s per breath'),
        findsOneWidget,
      );
      expect(find.text('Round 1'), findsOneWidget);
      expect(find.text('0:45'), findsOneWidget);
      expect(find.text('1:02'), findsOneWidget);
      expect(find.text('Heart-rate trace'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      await tap(tester, filter('breathing'));
      expect(find.text('3 sessions · 2 active days'), findsOneWidget);
      expect(dayCell(second), findsOneWidget);
      await tap(tester, filter('bath'));
      expect(find.textContaining('No matches'), findsOneWidget);
      await tap(tester, filter('bath'));
      expect(find.textContaining('No matches'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'month picker jumps across years and list opens the latest day first',
    (tester) async {
      await history(tester, records, de: true, dark: true);
      final local = MaterialLocalizations.of(
        tester.element(find.byType(TrainingHistory)),
      );
      await tap(tester, find.byType(NordicDropdown<DateTime>));
      await tap(tester, find.text(local.formatMonthYear(archive)));
      expect(find.text('1 Einheit · 1 aktiver Tag'), findsOneWidget);
      expect(dayCell(archive), findsOneWidget);
      await tap(tester, find.byType(NordicDropdown<DateTime>));
      await tap(tester, find.text(local.formatMonthYear(first)));
      await tap(tester, find.byTooltip('Liste anzeigen'));
      expect(
        tester.getTopLeft(dayCell(second)).dy,
        lessThan(tester.getTopLeft(dayCell(first)).dy),
      );
      await tap(tester, dayCell(second));
      expect(find.text('Dusche'), findsOneWidget);
      expect(find.byType(HeartRateChart), findsNothing);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      await tap(tester, find.byTooltip('Kalender anzeigen'));
      await tester.fling(dayCell(second), const Offset(-240, 0), 2000);
      await tester.pumpAndSettle();
      expect(find.text(local.formatMonthYear(now)), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('tap and drag select measured breathing samples across gaps', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeartRateChart(session: breath, language: 'en'),
        ),
      ),
    );
    final plot = find.byKey(const ValueKey('pulse-plot'));
    final rect = tester.getRect(plot);
    await tester.tapAt(rect.centerLeft + const Offset(1, 0));
    await tester.pumpAndSettle();
    expect(find.text('0:00 · 90 bpm'), findsOneWidget);
    await tester.dragFrom(
      rect.centerLeft + const Offset(1, 0),
      Offset(rect.width - 4, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('12:20 · 78 bpm'), findsOneWidget);
    await tester.tapAt(rect.centerLeft + Offset(rect.width * .3, 0));
    await tester.pumpAndSettle();
    expect(find.text('1:00 · 75 bpm'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'large text and narrow displays keep filters and details usable',
    (tester) async {
      await history(
        tester,
        [
          breath,
          {
            ...session(first, 'bath', seconds: 60),
            'temperature': 9.5,
            'manual': true,
          },
        ],
        width: 320,
        scale: 2,
        de: true,
        dark: true,
      );
      await tap(tester, find.byTooltip('Voriger Monat'));
      await tap(tester, filter('bath'));
      await tap(tester, find.byTooltip('Liste anzeigen'));
      await tap(tester, dayCell(first));
      expect(find.text('9,5 °C'), findsOneWidget);
      expect(find.text('Manuell nachgetragen'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      await tap(tester, filter('breathing'));
      await tap(tester, dayCell(first));
      await tester.ensureVisible(find.byType(HeartRateChart));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
