import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'breathing.dart';
import 'nordic.dart';

class ColdSetup extends StatelessWidget {
  const ColdSetup({
    super.key,
    required this.language,
    required this.kind,
    required this.goal,
    required this.temperature,
    required this.onKind,
    required this.onGoal,
    required this.onTemperature,
    required this.manualButton,
    required this.onGuide,
  });
  final String language, kind;
  final int goal;
  final double? temperature;
  final ValueChanged<String> onKind;
  final ValueChanged<int> onGoal;
  final ValueChanged<double?> onTemperature;
  final VoidCallback onGuide;
  final Widget manualButton;
  String t(String de, String en) => language == 'de' ? de : en;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shower = kind == 'shower';
    final colors = theme.colorScheme;
    final divider = colors.outline.withValues(alpha: .18);
    Widget mode(IconData icon, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (MediaQuery.textScalerOf(context).scale(16) <= 21) ...[
          Builder(
            builder: (context) => Icon(
              icon,
              size: 19,
              color: DefaultTextStyle.of(context).style.color,
            ),
          ),
          const SizedBox(width: 8),
        ],
        Text(label),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NordicCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NordicSegmented<String>(
                segments: [
                  ButtonSegment(
                    value: 'shower',
                    label: mode(Icons.shower_outlined, t('Dusche', 'Shower')),
                  ),
                  ButtonSegment(
                    value: 'bath',
                    label: mode(Icons.ac_unit_rounded, t('Eisbad', 'Ice bath')),
                  ),
                ],
                selected: {kind},
                onSelectionChanged: (v) => onKind(v.first),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 16, 2, 14),
                child: Text(
                  shower
                      ? t(
                          'Dusche warm und wechsle zum Schluss kurz auf kühl. Atme normal weiter.',
                          'Start warm and finish with a brief cool rinse. Breathe normally.',
                        )
                      : t(
                          'Nur in Begleitung und mit sicherem Ausstieg. Atme normal und halte nie die Luft an.',
                          'Have someone with you and a safe way out. Breathe normally and never hold your breath.',
                        ),
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: colors.onSurfaceVariant,
                    fontSize: 15,
                  ),
                ),
              ),
              Divider(height: 1, color: divider),
              const SizedBox(height: 10),
              NordicStepper(
                label: t('Optionale Zielzeit', 'Optional target time'),
                language: language,
                value: goal,
                minimum: 0,
                maximum: 1800,
                step: 15,
                display: goal == 0
                    ? t('Ohne', 'None')
                    : durationLabel(goal * 1000),
                onChanged: onGoal,
              ),
              if (goal != 0)
                Align(
                  alignment: Alignment.centerLeft,
                  child: NordicLink(
                    label: t('Ohne Zielzeit', 'No target'),
                    icon: Icons.timer_off_outlined,
                    onTap: () => onGoal(0),
                  ),
                )
              else if (shower)
                Align(
                  alignment: Alignment.centerLeft,
                  child: NordicLink(
                    label: t('30 Sekunden wählen', 'Use 30 seconds'),
                    icon: Icons.timer_outlined,
                    onTap: () => onGoal(30),
                  ),
                ),
              Divider(color: divider),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  t('Temperatur', 'Temperature'),
                  style: theme.textTheme.bodyMedium!.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  temperature == null
                      ? t('Keine Angabe', 'Not recorded')
                      : t('Manuell gemessen', 'Measured manually'),
                  style: theme.textTheme.bodySmall!.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                value: temperature != null,
                onChanged: (enabled) => onTemperature(enabled ? 5 : null),
              ),
              if (temperature != null)
                NordicStepper(
                  language: language,
                  label: t('Wasser', 'Water'),
                  value: temperature!.round(),
                  minimum: -2,
                  maximum: 40,
                  onChanged: (v) => onTemperature(v.toDouble()),
                  display: '${temperature!.round()} °C',
                ),
              const SizedBox(height: 12),
              manualButton,
            ],
          ),
        ),
        NordicCard(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t(
                  'Der Timer zählt auch ohne Ziel. Beende die Einheit jederzeit, besonders wenn es dir nicht gut geht.',
                  'The timer also runs without a target. Stop whenever you want, especially if you feel unwell.',
                ),
                style: theme.textTheme.bodyMedium!.copyWith(fontSize: 15),
              ),
              NordicLink(
                icon: Icons.menu_book_rounded,
                label: t('Sicher in die Kälte', 'Cold exposure basics'),
                onTap: onGuide,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class ColdTimer extends StatelessWidget {
  const ColdTimer({
    super.key,
    required this.active,
    required this.language,
    required this.heartStatus,
    required this.onStop,
  });
  final Map<String, dynamic> active;
  final String language, heartStatus;
  final VoidCallback? onStop;
  String t(String de, String en) => language == 'de' ? de : en;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final elapsed = (active['durationMs'] as num? ?? 0).toInt();
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final goal = (active['goalSeconds'] as num? ?? 0).toInt() * 1000;
    final reached =
        goal > 0 && (active['goalReached'] == true || elapsed >= goal);
    final temp = active['temperature'] as num?;
    final bpm = active['bpm'] as num?;
    final remote = active['remote'] == true;
    final remaining = goal - elapsed;
    final name = active['kind'] == 'bath'
        ? t('Eisbad läuft', 'Ice bath running')
        : t('Dusche läuft', 'Shower running');
    final targetText = goal == 0
        ? t('Ohne Zielzeit', 'No target')
        : reached
        ? t('Zielzeit erreicht', 'Target reached')
        : '${t("Noch", "Left")} ${durationLabel(((remaining + 999) ~/ 1000) * 1000)}';
    final title = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (remote) ...[
            Icon(Icons.watch_rounded, color: colors.primary, size: 20),
            const SizedBox(width: 8),
          ],
          Text(name, style: theme.textTheme.titleLarge),
        ],
      ),
    );
    final double? progress = goal <= 0
        ? null
        : reached
        ? 1
        : (elapsed / goal).clamp(0, 1);
    final dial = CustomPaint(
      painter: _ColdDial(progress: progress, dark: dark),
      child: FractionallySizedBox(
        widthFactor: .68,
        heightFactor: .62,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Icon(
                  reached
                      ? Icons.check_circle_outline_rounded
                      : active['kind'] == 'bath'
                      ? Icons.ac_unit_rounded
                      : Icons.water_drop_outlined,
                  size: 25,
                  color: colors.primary,
                ),
              ),
            ),
            Flexible(
              flex: 3,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  durationLabel(elapsed),
                  style: theme.textTheme.headlineLarge!.copyWith(
                    fontSize: 68,
                    letterSpacing: -2.2,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            Flexible(
              child: Semantics(
                liveRegion: reached,
                value: progress == null ? null : '${(100 * progress).floor()}%',
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    targetText,
                    style: theme.textTheme.labelLarge!.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    final details = [
      if (goal > 0) '${t("Ziel", "Target")} · ${durationLabel(goal)}',
      if (temp != null)
        '${temp.toDouble() == temp.round() ? temp.round() : temp} °C',
      if (bpm != null) '♥ ${bpm.round()} bpm',
    ];
    final facts = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 5,
      children: [
        if (details.isNotEmpty)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 16,
            runSpacing: 4,
            children: [
              for (final fact in details)
                Text(
                  fact,
                  style: theme.textTheme.bodyMedium!.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        if (bpm == null && heartStatus.isNotEmpty)
          Text(
            heartStatus,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall!.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        if (remote)
          Text(
            t('Die Uhr zeichnet auf.', 'Recording on your watch.'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall!.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
      ],
    );
    final caution = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        t('Normal weiteratmen.', 'Keep breathing normally.'),
        style: theme.textTheme.titleMedium,
      ),
    );
    final stop = NordicButton.icon(
      onPressed: onStop,
      tone: NordicTone.sun,
      icon: const Icon(Icons.stop_rounded),
      height: 56,
      radius: 30,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      label: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(t('Beenden', 'Finish')),
      ),
    );
    // Keep the timer and stop control in view. In short windows the dial
    // already shows the time left, so use a single line for sensor readings.
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth > box.maxHeight && box.maxWidth > 260;
        final compact = box.maxHeight < 440;
        final short =
            compact || MediaQuery.textScalerOf(context).scale(16) > 22;
        final diameter = (box.maxHeight * (wide ? 0.70 : 0.46)).clamp(
          60.0,
          wide ? box.maxWidth * 0.32 : 282.0,
        );
        final readout = SizedBox.square(dimension: diameter, child: dial);
        final readings = details.skip(goal > 0 ? 1 : 0).join('  ·  ');
        final heading = [
          title,
          if (!wide) ...[SizedBox(height: compact ? 8 : 16), readout],
          if (!short) ...[
            const SizedBox(height: 12),
            facts,
          ] else if (readings.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(readings),
          ],
          SizedBox(height: compact ? 6 : 18),
          caution,
        ];
        final controls = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: heading,
                ),
              ),
            ),
            const SizedBox(height: 10),
            stop,
          ],
        );
        return Align(
          alignment: Alignment.topCenter,
          child: NordicCard(
            padding: EdgeInsets.symmetric(
              vertical: compact ? 10 : 20,
              horizontal: compact ? 14 : 20,
            ),
            child: wide
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      readout,
                      const SizedBox(width: 24),
                      Expanded(child: controls),
                    ],
                  )
                : controls,
          ),
        );
      },
    );
  }
}

/// A target-free session has a quiet dial, with no implied finish line.
class _ColdDial extends CustomPainter {
  const _ColdDial({required this.progress, required this.dark});

  final double? progress;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * .46;
    final face = Rect.fromCircle(center: center, radius: radius);
    final ice = dark ? const Color(0xFF67CFE2) : const Color(0xFF63B8CE);
    final ink = dark ? const Color(0xFF8EE6F5) : const Color(0xFF07516D);
    final paint = Paint();
    canvas.drawCircle(
      center,
      radius,
      paint
        ..shader = RadialGradient(
          colors: [
            ice.withValues(alpha: 0),
            ice.withValues(alpha: dark ? .10 : .13),
          ],
          stops: const [.4, 1],
        ).createShader(face),
    );

    // Five-unit divisions remain legible on a compact landscape dial.
    final step = radius < 88 ? 5 : 1;
    paint
      ..shader = null
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 60; i += step) {
      final major = i % 5 == 0;
      final unit = Offset.fromDirection(i * math.pi / 30);
      canvas.drawLine(
        center + unit * (radius * .90),
        center + unit * (radius * (major ? .835 : .873)),
        paint
          ..strokeWidth = major ? 1.5 : 1
          ..color = ink.withValues(alpha: major ? .54 : .24),
      );
    }

    final fraction = progress;
    canvas.drawCircle(
      center,
      radius,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(3, radius * .052)
        ..color = ice.withValues(alpha: .23),
    );
    if (fraction == null) return;
    const start = -math.pi / 2;
    final sweep = fraction * 2 * math.pi;
    if (fraction > 0) {
      canvas.drawArc(
        face,
        start,
        sweep,
        false,
        paint
          ..color = Colors.white
          ..shader = SweepGradient(
            transform: const GradientRotation(start),
            colors: dark
                ? const [
                    Color(0xFF2688A0),
                    Color(0xFF78DCE3),
                    Color(0xFFB6F7F1),
                  ]
                : const [
                    Color(0xFF7BCDD9),
                    Color(0xFF148DA6),
                    Color(0xFF065168),
                  ],
          ).createShader(face),
      );
    }

    final hand = center + Offset.fromDirection(start + sweep, radius);
    canvas.drawCircle(
      hand,
      radius * .077,
      paint
        ..shader = null
        ..style = PaintingStyle.fill
        ..color = dark ? const Color(0xFF0D2738) : Colors.white,
    );
    canvas.drawCircle(hand, radius * .056, paint..color = sun);
  }

  @override
  bool shouldRepaint(_ColdDial oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.dark != dark;
}
