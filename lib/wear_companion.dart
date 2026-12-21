import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'breathing.dart';
import 'fjord_scene.dart' show EasyHofMark;
import 'nordic.dart';
import 'wear_scroll.dart';
import 'water_lock.dart';

/// A circular interaction area on every watch. Rectangular surplus remains scenery.
class WearCompanion extends StatefulWidget {
  const WearCompanion({
    super.key,
    required this.data,
    required this.language,
    required this.busy,
    this.error,
    required this.onStartCold,
    required this.onStopCold,
    required this.onStartPulse,
    required this.onStopPulse,
  });
  final Map<String, dynamic> data;
  final String language;
  final bool busy;
  final String? error;
  final Future<void> Function(String, int, double?) onStartCold;
  final VoidCallback onStopCold, onStartPulse, onStopPulse;
  @override
  State<WearCompanion> createState() => _WearCompanionState();
}

enum _Page { home, time, temperature }

class _WearCompanionState extends State<WearCompanion> {
  _Page page = _Page.home;
  String kind = 'shower';
  int seconds = 30;
  int temperature = 5;
  bool timed = true, measured = false;

  @override
  void didUpdateWidget(covariant WearCompanion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (phoneRequest != null ||
        (oldWidget.data['active'] != null && widget.data['active'] == null) ||
        (oldWidget.data['watchPulse'] != null &&
            widget.data['watchPulse'] == null)) {
      page = _Page.home;
    }
  }

  String t(String de, String en) => widget.language == 'de' ? de : en;

  String activity(Object? name) => switch (name) {
    'bath' => t('Eisbad', 'Ice bath'),
    'shower' => t('Dusche', 'Shower'),
    _ => t('Atmen', 'Breathe'),
  };

  void selectKind(String value) => setState(() {
    kind = value;
    seconds = 30;
    timed = value == 'shower';
    temperature = 5;
    measured = false;
    page = _Page.time;
  });

  void back() => setState(() {
    page = page == _Page.temperature ? _Page.time : _Page.home;
  });

  Widget button(
    Widget child,
    VoidCallback? onTap, {
    NordicTone tone = NordicTone.ice,
    double height = 42,
    double fontSize = 14,
  }) => NordicButton(
    height: height,
    minWidth: 32,
    fontSize: fontSize,
    radius: 22,
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    tone: tone,
    onPressed: widget.busy ? null : onTap,
    child: FittedBox(fit: BoxFit.scaleDown, child: child),
  );

  Widget caption(String text, {double size = 13, Color? color}) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w600,
      height: 1.16,
      color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );

  Widget actions(
    double diameter, {
    required String action,
    required VoidCallback onAction,
    required IconData icon,
    required String secondary,
    required VoidCallback? onSecondary,
  }) {
    final compact = diameter < 188;
    final height = compact ? 36.0 : 40.0;
    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: diameter * .68,
        child: Row(
          children: [
            if (onSecondary != null) ...[
              SizedBox(
                width: compact ? 40 : 44,
                child: button(
                  Icon(icon, size: 20, semanticLabel: secondary),
                  onSecondary,
                  height: height,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: button(
                Text(action),
                onAction,
                tone: NordicTone.sun,
                height: height,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Phone requests can outlive the sender in the local Data Layer cache.
  /// Mirror the freshness window used by BreathingPulseService.
  Map? get phoneRequest {
    final request = widget.data['breathingRequest'];
    if (request is! Map || request['ended'] == true) return null;
    final sent = request['sentAt'];
    if (sent is! num) return null;
    final age = DateTime.now().millisecondsSinceEpoch - sent;
    return age >= 0 && age <= 30000 ? request : null;
  }

  List<Widget> home(double diameter) {
    final compact = diameter < 180;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
    final request = phoneRequest;
    final cold = request?['kind'] == 'bath' || request?['kind'] == 'shower';
    final gap = SizedBox(height: compact ? 6 : 9);
    Widget shortcut(String value) {
      final shower = value == 'shower';
      return button(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              shower ? Icons.shower_rounded : Icons.ac_unit_rounded,
              size: 19,
            ),
            Text(activity(value), style: const TextStyle(height: 1.2)),
          ],
        ),
        () => selectKind(value),
        tone: shower ? NordicTone.sun : NordicTone.ice,
        height: compact ? 40 : 47,
        fontSize: 13,
      );
    }

    return [
      Semantics(
        header: true,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const EasyHofMark(size: 20),
            const SizedBox(width: 4),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Easy Hof',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
          ],
        ),
      ),
      gap,
      if (request != null) ...[
        Icon(
          Icons.phone_android_rounded,
          size: compact ? 26 : 31,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 3),
        caption(
          request['paused'] == true
              ? t('Pause am Handy', 'Paused on phone')
              : t('Training am Handy', 'Training on phone'),
        ),
      ] else if (largeText) ...[
        shortcut('shower'),
        gap,
        shortcut('bath'),
      ] else
        Row(
          children: [
            Expanded(child: shortcut('shower')),
            const SizedBox(width: 8),
            Expanded(child: shortcut('bath')),
          ],
        ),
      gap,
      Padding(
        padding: EdgeInsets.symmetric(horizontal: diameter * .035),
        child: button(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.monitor_heart_outlined, size: 17),
                  const SizedBox(width: 5),
                  Text(
                    cold
                        ? t('Puls teilen', 'Share pulse')
                        : activity('breathing'),
                    style: const TextStyle(height: 1.12),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                cold
                    ? activity(request?['kind'])
                    : t('Puls übertragen', 'Share pulse'),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                  height: 1.15,
                ),
              ),
            ],
          ),
          widget.onStartPulse,
          height: compact ? 40 : 45,
        ),
      ),
    ];
  }

  List<Widget> setup(double diameter) {
    final time = page == _Page.time;
    final compact = diameter < 188;
    final label = time
        ? t('Zielzeit', 'Target time')
        : t('Temperatur', 'Temperature');
    final selected = time ? timed : measured;
    final value = selected
        ? (time ? durationLabel(seconds * 1000) : '$temperature °C')
        : t('Ohne', 'None');
    final selectedTime = timed
        ? durationLabel(seconds * 1000)
        : t('ohne Ziel', 'no target');
    final hint = switch ((time, kind)) {
      (false, _) => t('Luft nie anhalten', 'No breath holds'),
      (true, 'bath') => t('Nie allein baden', 'Never bathe alone'),
      _ =>
        compact
            ? t('Zielzeit optional', 'Target is optional')
            : t('Langsam beginnen', 'Start gradually'),
    };
    final small = compact ? 36.0 : 40.0;
    final colors = Theme.of(context).colorScheme;
    void toggle() => setState(() {
      if (time) {
        timed = !timed;
      } else {
        measured = !measured;
      }
    });

    void adjust(int direction) => setState(() {
      if (time) {
        final next = (timed ? seconds : 0) + direction * 30;
        timed = next > 0;
        if (timed) seconds = math.min(next, 1800);
      } else {
        if (measured) temperature = (temperature + direction).clamp(-2, 40);
        measured = true;
      }
    });

    Widget change(bool more) {
      final enabled = time
          ? (more ? !timed || seconds < 1800 : timed)
          : (more
                ? !measured || temperature < 40
                : measured && temperature > -2);
      final description = switch ((time, more)) {
        (true, true) => t('30 Sekunden mehr', 'Add 30 seconds'),
        (true, false) => t('30 Sekunden weniger', 'Subtract 30 seconds'),
        (false, true) when !measured => t(
          'Temperatur angeben',
          'Set temperature',
        ),
        (false, true) => t('Ein Grad mehr', 'Add one degree'),
        (false, false) => t('Ein Grad weniger', 'Subtract one degree'),
      };
      return SizedBox(
        width: compact ? 40 : 44,
        child: button(
          Text(more ? '+' : '−', semanticsLabel: description),
          enabled ? () => adjust(more ? 1 : -1) : null,
          height: small,
          fontSize: 21,
        ),
      );
    }

    return [
      Semantics(
        checked: selected,
        enabled: !widget.busy,
        label: time
            ? t('Zielzeit verwenden', 'Use target time')
            : t('Temperatur speichern', 'Record temperature'),
        onTap: widget.busy ? null : toggle,
        excludeSemantics: true,
        child: InkWell(
          onTap: widget.busy ? null : toggle,
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: compact ? 36 : 38,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: diameter * .07),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      selected
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      size: 19,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      Row(
        children: [
          change(false),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  semanticsLabel: selected
                      ? value
                      : t('Ohne Angabe', 'Not recorded'),
                  style: TextStyle(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? colors.onSurface
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          change(true),
        ],
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Column(
          children: [
            if (!compact)
              caption(
                time
                    ? '${activity(kind)} · optional'
                    : '${activity(kind)} · $selectedTime',
                size: 12,
              ),
            caption(hint, size: 12, color: sun),
          ],
        ),
      ),
      actions(
        diameter,
        action: time ? t('Weiter', 'Next') : t('Starten', 'Start'),
        onAction: time
            ? () => setState(() => page = _Page.temperature)
            : () => widget.onStartCold(
                kind,
                timed ? seconds : 0,
                measured ? temperature.toDouble() : null,
              ),
        icon: Icons.arrow_back_rounded,
        secondary: t('Zurück', 'Back'),
        onSecondary: back,
      ),
    ];
  }

  String pulseStatus(Map record) => switch (record['hrStatus']) {
    'denied' || 'stopped' => t('Puls inaktiv', 'Pulse off'),
    'busy' => t('Sensor belegt', 'Sensor busy'),
    'unavailable' => t('Kein Sensor', 'Unavailable'),
    'stale' || 'ok' => t('Kein Signal', 'No signal'),
    _ => t('Warte auf Puls', 'Waiting for pulse'),
  };

  Widget recording(BuildContext context, Map record, bool remote, double d) {
    final colors = Theme.of(context).colorScheme;
    final locked = WearWaterLock.lockedOf(context);
    final relock = WearWaterLock.relockOf(context);
    final waiting = remote && record['waiting'] == true;
    final request = phoneRequest;
    final phoneStatus = request == null || request['id'] != record['id']
        ? t('Letzter Stand', 'Last update')
        : request['paused'] == true
        ? t('Pause am Handy', 'Paused on phone')
        : t('Training am Handy', 'Training on phone');
    final elapsed = (record['durationMs'] as num? ?? 0).toInt();
    final goal = (record['goalSeconds'] as num? ?? 0).toInt() * 1000;
    final reached =
        goal > 0 && (record['goalReached'] == true || elapsed >= goal);
    final temp = record['temperature'];
    final degrees = temp is num
        ? ' · ${temp.toStringAsFixed(temp % 1 == 0 ? 0 : 1).replaceFirst('.', t(',', '.'))} °C'
        : '';
    final bpm = record['bpm'];
    final rate = bpm == null ? pulseStatus(record) : '$bpm bpm';
    final clock = durationLabel(elapsed);

    Widget line(Widget content, {int flex = 2}) => Expanded(
      flex: flex,
      child: FittedBox(fit: BoxFit.scaleDown, child: content),
    );

    Widget pulse() => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.favorite_rounded,
          color: sun,
          size: remote && bpm != null ? 21 : 15,
        ),
        const SizedBox(width: 4),
        caption(
          rate,
          size: remote && bpm != null ? 27 : 15,
          color: colors.onSurface,
        ),
      ],
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        if (goal > 0)
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: CircularProgressIndicator(
                value: (elapsed / goal).clamp(0, 1),
                strokeWidth: 3,
                strokeCap: StrokeCap.round,
                color: reached ? sun : colors.primary,
                backgroundColor: colors.primary.withValues(alpha: .18),
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(d * .15, d * .10, d * .15, 0),
          child: Column(
            children: [
              line(
                SizedBox(
                  width: d * .58,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: widget.error != null
                        ? Semantics(
                            liveRegion: true,
                            excludeSemantics: true,
                            label: widget.error,
                            child: caption(
                              t('Erneut versuchen', 'Try again'),
                              color: colors.error,
                            ),
                          )
                        : caption(
                            '${activity(record['kind'])}$degrees',
                            size: 15,
                            color: colors.primary,
                          ),
                  ),
                ),
              ),
              if (waiting) ...[
                line(
                  Icon(
                    Icons.phone_android_rounded,
                    color: colors.primary,
                    size: 32,
                  ),
                  flex: 4,
                ),
                line(
                  caption(
                    t('Am Handy starten', 'Start on phone'),
                    size: 15,
                    color: colors.onSurface,
                  ),
                ),
                line(caption(t('Bis zu 3 Min. bereit', 'Ready for 3 min'))),
              ] else if (remote) ...[
                line(pulse(), flex: 4),
                line(caption(phoneStatus)),
                line(caption(clock, size: 15)),
              ] else ...[
                line(
                  Text(
                    clock,
                    style: const TextStyle(
                      fontFamily: 'Manrope',
                      fontFeatures: [FontFeature.tabularFigures()],
                      fontWeight: FontWeight.w700,
                      fontSize: 44,
                      height: 1.06,
                    ),
                  ),
                  flex: 5,
                ),
                if (goal > 0)
                  line(
                    Semantics(
                      liveRegion: reached,
                      child: caption(
                        reached
                            ? t('Ziel erreicht', 'Target reached')
                            : '${t('Ziel', 'Target')} ${durationLabel(goal)}',
                        color: reached ? sun : colors.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  line(caption(t('Ruhig weiteratmen', 'Breathe steadily'))),
                line(pulse()),
              ],
              SizedBox(height: d * .025),
              SizedBox(
                height: d * WearWaterLock.controlsFraction,
                child: locked
                    ? null
                    : actions(
                        d,
                        action: remote
                            ? t('Puls aus', 'Stop pulse')
                            : t('Beenden', 'Finish'),
                        onAction: remote
                            ? widget.onStopPulse
                            : widget.onStopCold,
                        icon: Icons.lock_outline_rounded,
                        secondary: t('Wieder sperren', 'Lock again'),
                        onSecondary: relock,
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget content(double d) {
    final active = widget.data['active'] as Map?;
    final record = active ?? widget.data['watchPulse'] as Map?;
    final cold =
        active != null ||
        record?['kind'] == 'shower' ||
        record?['kind'] == 'bath';
    final editing = record == null && page != _Page.home;
    final error = widget.error;
    return PopScope(
      canPop: !editing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && editing && !widget.busy) back();
      },
      child: WearWaterLock(
        language: widget.language,
        allowTouchUnlock: widget.data['hasRotary'] == false,
        haptics: widget.data['companionSettings']?['haptics'] != false,
        activeId: cold ? (record?['id'] ?? record?['kind']).toString() : null,
        child: record != null
            ? Builder(
                builder: (context) =>
                    recording(context, record, active == null, d),
              )
            : WearScroll(
                key: ValueKey((page, error)),
                padding: EdgeInsets.fromLTRB(
                  d * .12,
                  math.max(
                    d * (editing ? .075 : .13),
                    (d - (editing ? 164 : 145)) / 2,
                  ),
                  d * .12,
                  d * .14,
                ),
                children: [
                  if (error != null)
                    Semantics(
                      liveRegion: true,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: caption(
                          error,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ...editing ? setup(d) : home(d),
                ],
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final d = math.min(box.maxWidth, box.maxHeight);
      return Center(
        child: ClipOval(
          child: SizedBox.square(
            dimension: d,
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              removeBottom: true,
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: content(d),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class WearConfirmation extends StatelessWidget {
  const WearConfirmation({
    super.key,
    required this.title,
    required this.message,
    required this.back,
    required this.accept,
  });
  final String title, message, back, accept;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final d = math.min(box.maxWidth, box.maxHeight);
      return Center(
        child: ClipOval(
          child: SizedBox.square(
            dimension: d,
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              child: WearScroll(
                padding: EdgeInsets.all(d * .16),
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    style: const TextStyle(fontSize: 14, height: 1.35),
                  ),
                  const SizedBox(height: 10),
                  for (final confirm in [true, false]) ...[
                    NordicButton(
                      height: 42,
                      fontSize: 14,
                      tone: confirm ? NordicTone.sun : NordicTone.ice,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 6,
                      ),
                      onPressed: () => Navigator.pop(context, confirm),
                      child: Text(
                        confirm ? accept : back,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
