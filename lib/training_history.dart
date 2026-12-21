import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'breathing.dart';
import 'nordic.dart';

DateTime? sessionDay(Map<String, dynamic> s) {
  final started = s['startedAt'];
  if (started is! String || s['deleted'] == true) return null;
  final date = DateTime.tryParse(started)?.toLocal();
  return date == null ? null : DateTime(date.year, date.month, date.day);
}

// Partial records remain visible for review. Only a completed session marks
// a practice day, matching the check marks on the Today screen.
bool _practised(Map<String, dynamic> session) =>
    session['interrupted'] != true && session['durationMs'] != 0;

int activeStreak(List<Map<String, dynamic>> sessions, DateTime now) => _streak(
  sessions.where(_practised).map(sessionDay).whereType<DateTime>().toSet(),
  now,
);

int _streak(Set<DateTime> days, DateTime now) {
  var date = DateTime(now.year, now.month, now.day);
  if (!days.contains(date)) {
    date = DateTime(date.year, date.month, date.day - 1);
  }
  var count = 0;
  while (days.contains(date)) {
    count++;
    date = DateTime(date.year, date.month, date.day - 1);
  }
  return count;
}

Color trainingColor(String kind) => switch (kind) {
  'breathing' => sun,
  'bath' => const Color(0xFF6CA9EF),
  _ => const Color(0xFF58B6AC),
};
IconData trainingIcon(String kind) => switch (kind) {
  'breathing' => Icons.air_rounded,
  'bath' => Icons.ac_unit_rounded,
  _ => Icons.shower_rounded,
};
String trainingName(String kind, bool de) => switch (kind) {
  'breathing' => de ? 'Atmen' : 'Breathing',
  'bath' => de ? 'Eisbad' : 'Ice bath',
  _ => de ? 'Dusche' : 'Shower',
};

class TrainingHistory extends StatefulWidget {
  const TrainingHistory({
    super.key,
    required this.sessions,
    required this.language,
    required this.onDelete,
    this.manualButton,
  });
  final List<Map<String, dynamic>> sessions;
  final String language;
  final Future<bool> Function(Map<String, dynamic>) onDelete;
  final Widget? manualButton;
  @override
  State<TrainingHistory> createState() => _TrainingHistoryState();
}

const _kinds = ['breathing', 'shower', 'bath'];
typedef _Session = Map<String, dynamic>;

DateTime _monthOf(DateTime date) => DateTime(date.year, date.month);

String _countLabel(int count, bool de) {
  if (count == 1) return de ? '1 Einheit' : '1 session';
  return de ? '$count Einheiten' : '$count sessions';
}

String _daysLabel(int days, bool de) {
  if (days == 1) return de ? '1 aktiver Tag' : '1 active day';
  return de ? '$days aktive Tage' : '$days active days';
}

int _milliseconds(_Session session) =>
    (session['durationMs'] as num? ?? 0).toInt();

String _totalTime(int ms) {
  final duration = Duration(milliseconds: ms);
  final hours = duration.inHours;
  final minutes = duration.inMinutes % 60;
  final seconds = duration.inSeconds % 60;
  if (hours > 0) return minutes == 0 ? '$hours h' : '$hours h $minutes min';
  if (minutes == 0) return '$seconds s';
  return seconds == 0 ? '$minutes min' : '$minutes min $seconds s';
}

class _TrainingHistoryState extends State<TrainingHistory> {
  // Follow the current month over midnight until a past month is selected.
  DateTime? selectedMonth;
  String? filter;
  bool asList = false;
  bool get de => widget.language == 'de';
  String t(String a, String b) => de ? a : b;

  void openDay(DateTime date, List<_Session> sessions) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (routeContext) => Localizations.override(
          context: routeContext,
          locale: Locale(widget.language),
          child: TrainingDay(
            date: date,
            sessions: sessions,
            filtered: filter != null,
            language: widget.language,
            onDelete: widget.onDelete,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final local = MaterialLocalizations.of(context);
    final today = DateTime.now();
    final current = _monthOf(today);
    final month = selectedMonth ?? current;
    final months = {current, month};
    final activeDays = <DateTime>{};
    final totals = <String, (int, int)>{};
    final byDay = <int, List<_Session>>{};
    var sessionCount = 0;
    for (final session in widget.sessions) {
      final day = sessionDay(session);
      final kind = session['kind'];
      if (day == null || kind is! String || !_kinds.contains(kind)) continue;
      if (_practised(session)) activeDays.add(day);
      final recordMonth = _monthOf(day);
      months.add(recordMonth);
      if (recordMonth != month) continue;
      final (count, time) = totals[kind] ?? (0, 0);
      totals[kind] = (count + 1, time + _milliseconds(session));
      if (filter != null && kind != filter) continue;
      sessionCount++;
      byDay.putIfAbsent(day.day, () => []).add(session);
    }
    final available = months.toList()..sort((a, b) => b.compareTo(a));
    final streak = month == current && filter == null
        ? _streak(activeDays, today)
        : 0;
    final canGoBack = month.year > 1 || month.month > 1;
    final canGoForward = month.isBefore(available.first);

    void chooseMonth(DateTime? date) {
      if (date == null || !mounted) return;
      setState(() => selectedMonth = date == current ? null : date);
    }

    void shift(int delta) {
      if (delta < 0 ? !canGoBack : !canGoForward) return;
      chooseMonth(DateTime(month.year, month.month + delta));
    }

    Widget monthLabel(DateTime date) => Text(
      local.formatMonthYear(date),
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontFamily: 'Manrope',
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    );
    final largeText = MediaQuery.textScalerOf(context).scale(18) > 22;
    final narrow = MediaQuery.sizeOf(context).width < 370 || largeText;
    final selector = months.length == 1
        ? Center(child: monthLabel(month))
        : NordicDropdown<DateTime>(
            value: month,
            height: 46,
            items: [
              for (final date in available)
                DropdownMenuItem(value: date, child: monthLabel(date)),
            ],
            onChanged: chooseMonth,
          );
    final previous = NordicIconButton(
      tooltip: t('Voriger Monat', 'Previous month'),
      onPressed: canGoBack ? () => shift(-1) : null,
      icon: const Icon(Icons.chevron_left_rounded),
    );
    final next = NordicIconButton(
      tooltip: t('Nächster Monat', 'Next month'),
      onPressed: canGoForward ? () => shift(1) : null,
      icon: const Icon(Icons.chevron_right_rounded),
    );
    final practiceDays = byDay.values
        .where((records) => records.any(_practised))
        .length;
    final summary = Semantics(
      liveRegion: true,
      child: Text(
        '${_countLabel(sessionCount, de)} · ${_daysLabel(practiceDays, de)}',
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    );
    final view = NordicIconButton(
      tooltip: asList
          ? t('Kalender anzeigen', 'Show calendar')
          : t('Liste anzeigen', 'Show list'),
      icon: Icon(
        asList ? Icons.calendar_month_rounded : Icons.view_list_rounded,
      ),
      onPressed: () => setState(() => asList = !asList),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NordicCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (narrow) ...[
                selector,
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [previous, view, next],
                ),
                const SizedBox(height: 8),
                Center(child: summary),
              ] else ...[
                Row(
                  children: [
                    previous,
                    const SizedBox(width: 8),
                    Expanded(child: selector),
                    const SizedBox(width: 8),
                    next,
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(child: summary),
                    const SizedBox(width: 6),
                    view,
                  ],
                ),
              ],
              if (totals.isNotEmpty || filter != null) ...[
                const SizedBox(height: 8),
                _KindFilters(
                  totals: totals,
                  selected: filter,
                  de: de,
                  onSelect: (kind) =>
                      setState(() => filter = filter == kind ? null : kind),
                ),
              ],
              const SizedBox(height: 16),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragEnd: (details) {
                  final speed = details.primaryVelocity ?? 0;
                  if (speed.abs() > 200) shift(speed > 0 ? -1 : 1);
                },
                child: _TrainingDays(
                  byDay: byDay,
                  month: month,
                  today: today,
                  asList: asList,
                  de: de,
                  open: openDay,
                ),
              ),
              if (byDay.isEmpty || streak > 1 || month == current)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    byDay.isEmpty
                        ? filter != null
                              ? t(
                                  'Keine Treffer. Tippe auf × für alle Einheiten.',
                                  'No matches. Tap × for all sessions.',
                                )
                              : t(
                                  'Hier erscheinen deine gespeicherten Einheiten.',
                                  'Your saved sessions will appear here.',
                                )
                        : streak > 1
                        ? t(
                            '$streak Tage in Folge aktiv',
                            '$streak active days in a row',
                          )
                        : t(
                            'Tippe auf eine Trainingsart zum Filtern.',
                            'Tap an activity to filter.',
                          ),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ),
              if (month != current)
                NordicLink(
                  icon: Icons.today_rounded,
                  label: t('Aktueller Monat', 'Current month'),
                  onTap: () => setState(() {
                    selectedMonth = null;
                    filter = null;
                    asList = false;
                  }),
                ),
            ],
          ),
        ),
        if (widget.manualButton != null) ...[
          const SizedBox(height: 12),
          widget.manualButton!,
        ],
      ],
    );
  }
}

class _KindFilters extends StatelessWidget {
  const _KindFilters({
    required this.totals,
    required this.selected,
    required this.de,
    required this.onSelect,
  });

  final Map<String, (int, int)> totals;
  final String? selected;
  final bool de;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final stacked =
          box.maxWidth < MediaQuery.textScalerOf(context).scale(240);
      final scheme = Theme.of(context).colorScheme;
      Widget tile(String kind) {
        final active = selected == kind;
        final name = trainingName(kind, de);
        final (count, ms) = totals[kind] ?? (0, 0);
        final color = trainingColor(kind);
        final textColor = active ? Colors.white : scheme.onSurface;
        final badge = Container(
          width: 30,
          height: 30,
          decoration: const BoxDecoration(color: fjord, shape: BoxShape.circle),
          child: Icon(
            active ? Icons.close_rounded : trainingIcon(kind),
            color: color,
            size: 19,
          ),
        );
        final number = Text(
          '$count',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: textColor,
          ),
        );
        final label = Text(
          name,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: textColor,
          ),
        );
        final duration = Text(
          count == 0 ? '–' : _totalTime(ms),
          style: TextStyle(fontSize: 12, color: textColor),
        );
        return Semantics(
          label:
              '$name, ${_countLabel(count, de)}${count > 0 ? ', ${_totalTime(ms)}' : ''}',
          hint: active
              ? (de ? 'Alle anzeigen' : 'Show all')
              : (de ? 'Nach Trainingsart filtern' : 'Filter by activity'),
          selected: active,
          button: true,
          child: Material(
            color: active ? fjord : color.withValues(alpha: .16),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              key: ValueKey('history-filter-$kind'),
              onTap: () => onSelect(kind),
              borderRadius: BorderRadius.circular(16),
              child: ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  child: stacked
                      ? Row(
                          children: [
                            badge,
                            const SizedBox(width: 8),
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [label, number, duration],
                              ),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                children: [
                                  badge,
                                  const SizedBox(width: 6),
                                  number,
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(fit: BoxFit.scaleDown, child: label),
                            FittedBox(fit: BoxFit.scaleDown, child: duration),
                          ],
                        ),
                ),
              ),
            ),
          ),
        );
      }

      if (stacked) {
        return Column(
          children: [
            for (final kind in _kinds) ...[
              if (kind != _kinds.first) const SizedBox(height: 6),
              tile(kind),
            ],
          ],
        );
      }
      return Row(
        children: [
          for (final kind in _kinds) ...[
            if (kind != _kinds.first) const SizedBox(width: 6),
            Expanded(child: tile(kind)),
          ],
        ],
      );
    },
  );
}

class _TrainingDays extends StatelessWidget {
  const _TrainingDays({
    required this.byDay,
    required this.month,
    required this.today,
    required this.asList,
    required this.de,
    required this.open,
  });

  final Map<int, List<_Session>> byDay;
  final DateTime month, today;
  final bool asList, de;
  final void Function(DateTime, List<_Session>) open;

  @override
  Widget build(BuildContext context) {
    final local = MaterialLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final firstIndex = local.firstDayOfWeekIndex;
    final offset = (month.weekday % 7 - firstIndex + 7) % 7;
    final count = DateUtils.getDaysInMonth(month.year, month.month);
    final height = MediaQuery.sizeOf(context).width < 260 ? 42.0 : 46.0;

    Widget cell(int day) {
      if (day < 1 || day > count) return SizedBox(height: height);
      final sessions = byDay[day] ?? const <_Session>[];
      final date = DateTime(month.year, month.month, day);
      final isToday = DateUtils.isSameDay(date, today);
      final kinds = _kinds.where(
        (kind) => sessions.any((s) => s['kind'] == kind),
      );
      final active = sessions.isNotEmpty;
      final tile = Container(
        height: height,
        width: asList ? 44 : null,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          border: isToday ? Border.all(color: sun, width: 2) : null,
          color: !active && isToday ? sun.withValues(alpha: .15) : null,
          gradient: active
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF127180), fjord],
                )
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$day',
                  style: TextStyle(
                    color: active
                        ? Colors.white
                        : date.isAfter(today)
                        ? scheme.onSurfaceVariant
                        : scheme.onSurface,
                    fontSize: 14,
                    fontWeight: active || isToday
                        ? FontWeight.w800
                        : FontWeight.w500,
                  ),
                ),
              ),
            ),
            if (active) ...[
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final kind in kinds)
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: trainingColor(kind),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
      final dateLabel = isToday
          ? '${de ? 'Heute' : 'Today'}, ${local.formatFullDate(date)}'
          : local.formatFullDate(date);
      if (!active) {
        return isToday
            ? Semantics(
                container: true,
                label: dateLabel,
                excludeSemantics: true,
                child: tile,
              )
            : ExcludeSemantics(child: tile);
      }
      final names = kinds.map((kind) => trainingName(kind, de)).join(', ');
      return Semantics(
        container: true,
        label: '$dateLabel, ${_countLabel(sessions.length, de)}, $names',
        button: true,
        child: InkWell(
          key: ValueKey('day-${date.year}-${date.month}-$day'),
          onTap: () => open(date, sessions),
          borderRadius: BorderRadius.circular(13),
          child: ExcludeSemantics(
            child: asList
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        tile,
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                local.formatMediumDate(date),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${_countLabel(sessions.length, de)} · $names',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  )
                : tile,
          ),
        ),
      );
    }

    if (asList) {
      return Column(
        children: [
          for (var day = count; day >= 1; day--)
            if (byDay.containsKey(day)) cell(day),
        ],
      );
    }
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Column(
        children: [
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Text(
                    local.narrowWeekdays[(firstIndex + i) % 7],
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var start = 1 - offset; start <= count; start += 7)
            Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(child: cell(start + col)),
              ],
            ),
        ],
      ),
    );
  }
}

class TrainingDay extends StatefulWidget {
  const TrainingDay({
    super.key,
    required this.date,
    required this.sessions,
    required this.language,
    required this.onDelete,
    this.filtered = false,
  });
  final DateTime date;
  final bool filtered;
  final List<Map<String, dynamic>> sessions;
  final String language;
  final Future<bool> Function(Map<String, dynamic>) onDelete;
  @override
  State<TrainingDay> createState() => _TrainingDayState();
}

class _TrainingDayState extends State<TrainingDay> {
  late final sessions = [...widget.sessions]
    ..sort(
      (a, b) => DateTime.parse(
        b['startedAt'],
      ).compareTo(DateTime.parse(a['startedAt'])),
    );
  bool busy = false;
  _Session? failed;
  bool get de => widget.language == 'de';
  String t(String a, String b) => de ? a : b;

  Future<void> remove(_Session session) async {
    if (busy) return;
    setState(() {
      busy = true;
      failed = null;
    });
    try {
      if (await widget.onDelete(session) && mounted) {
        setState(() => sessions.remove(session));
      }
    } catch (_) {
      if (mounted) setState(() => failed = session);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 260;
    return Scaffold(
      appBar: NordicAppBar(
        toolbarHeight: compact ? 44 : 56,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            MaterialLocalizations.of(context).formatShortDate(widget.date),
            style: TextStyle(fontSize: compact ? 15 : 20),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: nordicPageWidth),
            child: ListView(
              padding: EdgeInsets.all(compact ? 16 : nordicPageInset),
              children: [
                if (sessions.isEmpty)
                  NordicCard(
                    child: Text(
                      widget.filtered
                          ? t(
                              'Keine passenden Einheiten an diesem Tag.',
                              'No matching sessions on this day.',
                            )
                          : t(
                              'An diesem Tag keine Einheiten.',
                              'No sessions on this day.',
                            ),
                    ),
                  ),
                for (final session in sessions)
                  NordicCard(
                    key: ObjectKey(session),
                    padding: EdgeInsets.all(compact ? 12 : 18),
                    child: sessionDetails(context, session),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget sessionDetails(BuildContext context, _Session session) {
    final theme = Theme.of(context);
    final kind = session['kind'] as String;
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(DateTime.parse(session['startedAt']).toLocal()),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final temperature = session['temperature'];
    final count = session['hrCount'] as num? ?? 0;
    final hasSamples = (session['hrSamples'] as List?)?.isNotEmpty ?? false;
    final manual = session['manual'] == true;
    final watch = session['source'] == 'wear';
    final interrupted = session['interrupted'] == true;
    final holds =
        (session['retentions'] as List?)?.whereType<num>().toList() ?? [];
    final plan = [
      if (session['rounds'] case final num rounds)
        rounds == 1
            ? t('1 Runde', '1 round')
            : t('$rounds Runden', '$rounds rounds'),
      if (session['breaths'] case final num breaths)
        t('$breaths Atemzüge je Runde', '$breaths breaths per round'),
      if (session['cycleSeconds'] case final num pace)
        t('$pace s pro Atemzug', '$pace s per breath'),
    ];

    Widget metric(String title, String value) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.bodySmall),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: theme.textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CircleAvatar(
              backgroundColor: fjord,
              child: Icon(trainingIcon(kind), color: trainingColor(kind)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trainingName(kind, de),
                    style: theme.textTheme.titleLarge,
                  ),
                  Text(time, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
        if (interrupted)
          Text(
            t('Vorzeitig beendet', 'Ended early'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 28,
          runSpacing: 12,
          children: [
            metric(
              t('Dauer', 'Duration'),
              durationLabel(_milliseconds(session)),
            ),
            if (temperature is num)
              metric(
                t('Temperatur', 'Temperature'),
                '${de ? '$temperature'.replaceAll('.', ',') : temperature} °C',
              ),
          ],
        ),
        if (kind == 'breathing' && plan.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            '${interrupted ? t('Geplant · ', 'Planned · ') : ''}${plan.join(' · ')}',
            style: theme.textTheme.bodyMedium,
          ),
        ],
        if (holds.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            t('Atempausen nach dem Ausatmen', 'Breath holds after exhaling'),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < holds.length; i++)
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: sun.withValues(alpha: .18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          t('Runde ${i + 1}', 'Round ${i + 1}'),
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(
                          durationLabel(holds[i].toInt()),
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (count > 0) ...[
          const SizedBox(height: 16),
          Text(
            '♥ Ø ${((session['hrSum'] as num) / count).round()} · ${session['hrMin']}–${session['hrMax']} bpm',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
        if (count > 0 || hasSamples)
          HeartRateChart(session: session, language: widget.language),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(
              manual
                  ? Icons.edit_outlined
                  : watch
                  ? Icons.watch_outlined
                  : Icons.smartphone_rounded,
              size: 18,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: failed == session
                  ? Semantics(
                      liveRegion: true,
                      child: Text(
                        t('Löschen fehlgeschlagen.', 'Could not delete.'),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    )
                  : Text(
                      manual
                          ? t('Manuell nachgetragen', 'Added manually')
                          : watch
                          ? t('Von der Uhr', 'From watch')
                          : t('Vom Smartphone', 'From phone'),
                      style: theme.textTheme.bodySmall,
                    ),
            ),
            NordicIconButton(
              tooltip: t('Löschen', 'Delete'),
              icon: const Icon(Icons.delete_outline),
              onPressed: busy ? null : () => remove(session),
            ),
          ],
        ),
      ],
    );
  }
}

class HeartRateChart extends StatefulWidget {
  const HeartRateChart({
    super.key,
    required this.session,
    required this.language,
  });
  final Map<String, dynamic> session;
  final String language;
  @override
  State<HeartRateChart> createState() => _HeartRateChartState();
}

class _HeartRateChartState extends State<HeartRateChart> {
  int? selected;
  @override
  Widget build(BuildContext context) {
    final points = (widget.session['hrSamples'] as List? ?? [])
        .whereType<List>()
        .where((p) => p.length == 2 && p[0] is num && p[1] is num)
        .map((p) => Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()))
        .toList();
    final de = widget.language == 'de';
    final compact = MediaQuery.sizeOf(context).width < 260;
    if (points.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          de
              ? 'Keine Verlaufsmessung vorhanden.'
              : 'No heart-rate trace available.',
        ),
      );
    }
    final duration = math
        .max(
          (widget.session['durationMs'] as num? ?? 1).toDouble(),
          points.last.dx,
        )
        .clamp(1.0, double.infinity)
        .toDouble();
    final minBpm = points.map((p) => p.dy).reduce(math.min).floor() - 5;
    final maxBpm = points.map((p) => p.dy).reduce(math.max).ceil() + 5;
    final index = selected?.clamp(0, points.length - 1);
    String reading(int i) =>
        '${durationLabel(points[i].dx.toInt())} · ${points[i].dy.round()} bpm';
    void select(int i) {
      if (i != selected) setState(() => selected = i);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text(
          de ? 'Pulsverlauf' : (compact ? 'Pulse trace' : 'Heart-rate trace'),
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: compact ? 12 : 16,
          ),
        ),
        Text(
          index == null
              ? (de
                    ? 'Tippen oder ziehen für Messwerte'
                    : 'Tap or drag to inspect readings')
              : reading(index),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, box) {
            void inspect(double x) {
              final time = x / box.maxWidth * duration;
              var nearest = 0;
              for (var i = 1; i < points.length; i++) {
                if ((points[i].dx - time).abs() <
                    (points[nearest].dx - time).abs()) {
                  nearest = i;
                }
              }
              select(nearest);
            }

            final next = (index ?? -1) + 1;
            final previous = (index ?? 0) - 1;
            return Semantics(
              label: de ? 'Pulsmesswerte' : 'Heart-rate readings',
              value: index == null
                  ? (de
                        ? '${points.length} Messwerte'
                        : '${points.length} readings')
                  : reading(index),
              onIncrease: next < points.length ? () => select(next) : null,
              increasedValue: next < points.length ? reading(next) : null,
              onDecrease: previous >= 0 ? () => select(previous) : null,
              decreasedValue: previous >= 0 ? reading(previous) : null,
              child: GestureDetector(
                key: const ValueKey('pulse-plot'),
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTapUp: (tap) => inspect(tap.localPosition.dx),
                onHorizontalDragStart: (drag) => inspect(drag.localPosition.dx),
                onHorizontalDragUpdate: (drag) =>
                    inspect(drag.localPosition.dx),
                child: SizedBox(
                  height: compact ? 80 : 130,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _HeartPainter(
                      points,
                      duration,
                      minBpm.toDouble(),
                      maxBpm.toDouble(),
                      Theme.of(context).colorScheme.primary,
                      index,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 4,
          children: [
            const Text('0:00'),
            Text(
              '$minBpm–$maxBpm bpm · ${de ? 'Skala' : 'scale'}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(durationLabel(duration.toInt())),
          ],
        ),
        Text(
          de
              ? 'Zeit seit Beginn · Lücken ohne Messwerte'
              : 'Time from start · gaps have no readings',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _HeartPainter extends CustomPainter {
  _HeartPainter(
    this.points,
    this.duration,
    this.low,
    this.high,
    this.color,
    this.selected,
  );
  final List<Offset> points;
  final double duration, low, high;
  final Color color;
  final int? selected;
  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = color.withValues(alpha: .15)
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    Offset place(Offset p) => Offset(
      (p.dx / duration * size.width).clamp(0, size.width).toDouble(),
      size.height - (p.dy - low) / (high - low) * size.height,
    );
    final line = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final markers = <int>{?selected};
    var start = 0;
    for (var i = 1; i <= points.length; i++) {
      if (i == points.length || points[i].dx - points[i - 1].dx > 15000) {
        markers.add(start);
        markers.add(i - 1);
        final path = Path()
          ..moveTo(place(points[start]).dx, place(points[start]).dy);
        for (var j = start + 1; j < i; j++) {
          final p = place(points[j]);
          path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(path, line);
        final fill = Path.from(path)
          ..lineTo(place(points[i - 1]).dx, size.height)
          ..lineTo(place(points[start]).dx, size.height)
          ..close();
        canvas.drawPath(
          fill,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color.withValues(alpha: .25),
                color.withValues(alpha: .01),
              ],
            ).createShader(Offset.zero & size),
        );
        start = i;
      }
    }
    for (final index in markers) {
      canvas.drawCircle(
        place(points[index]),
        selected == index ? 5 : 3,
        Paint()..color = color,
      );
    }
    if (selected != null) {
      final p = place(points[selected!]);
      canvas.drawLine(
        Offset(p.dx, 0),
        Offset(p.dx, size.height),
        Paint()
          ..color = color.withValues(alpha: .4)
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(_HeartPainter old) => true;
}
