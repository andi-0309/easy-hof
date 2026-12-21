import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'breathing.dart';
import 'nordic.dart';

class BreathingPage extends StatefulWidget {
  const BreathingPage({
    super.key,
    required this.session,
    required this.language,
    required this.voice,
    required this.onToggleVoice,
    required this.onTogglePause,
    required this.onFinish,
    required this.onBreatheAgain,
    required this.onExhale,
    required this.onRetry,
    this.onStartHold,
    this.onDiscard,
    this.error,
    this.heartRate,
    this.pendingSave = false,
    this.coldActive = false,
  });
  final BreathingSession session;
  final String language;
  final bool voice, pendingSave, coldActive;
  final String? error;
  final Map<String, dynamic>? heartRate;
  final VoidCallback? onStartHold, onDiscard;
  final VoidCallback onToggleVoice,
      onTogglePause,
      onFinish,
      onBreatheAgain,
      onExhale,
      onRetry;

  @override
  State<BreathingPage> createState() => _BreathingPageState();
}

class _BreathingPageState extends State<BreathingPage> {
  bool showHoldTime = true;
  BreathingSession get b => widget.session;
  String t(String de, String en) => widget.language == 'de' ? de : en;

  bool get ended => widget.pendingSave || b.phase == BreathPhase.done;
  bool get stopped => ended || widget.coldActive || b.paused;
  bool get holding => !stopped && b.phase == BreathPhase.retention;

  (String, String) get guidance {
    if (ended) {
      return (
        t('Einheit beendet', 'Session complete'),
        t(
          'Atme normal weiter. Bleib noch kurz sitzen oder liegen.',
          'Breathe normally. Stay seated or lying down for a moment.',
        ),
      );
    }
    if (widget.coldActive) {
      return (
        t('Pausiert', 'Paused'),
        t(
          'Kältetraining erkannt. Atme normal weiter und beende die Atemübung.',
          'Cold training detected. Breathe normally and finish the breathing session.',
        ),
      );
    }
    if (b.paused) {
      return (
        t('Pausiert', 'Paused'),
        b.restartsRound
            ? t(
                'Atme normal weiter. Beim Fortsetzen beginnt diese Runde von vorn.',
                'Breathe normally. This round will start over when you resume.',
              )
            : t(
                'Atme normal weiter. Mach erst weiter, wenn du bereit bist.',
                'Breathe normally. Resume when you feel ready.',
              ),
      );
    }
    return switch (b.phase) {
      BreathPhase.inhale => (
        t('Einatmen', 'Breathe in'),
        t(
          'Atme tief ein. Der Bauch hebt sich.',
          'Breathe deeply and let your belly rise.',
        ),
      ),
      BreathPhase.exhale when b.isFinalExhale => (
        t('Locker ausatmen', 'Exhale gently'),
        t(
          'Lass die Luft locker ausströmen. Dann halte inne.',
          'Let the air out gently, then hold.',
        ),
      ),
      BreathPhase.exhale => (
        t('Ausatmen', 'Breathe out'),
        t(
          'Lass die Luft durch den Mund los.',
          'Let the air out gently through your mouth.',
        ),
      ),
      BreathPhase.retention => (
        t('Atempause', 'Hold after exhaling'),
        t(
          'Beim ersten Atemimpuls tief einatmen und hier tippen.',
          'As soon as you need air, breathe in deeply and tap here.',
        ),
      ),
      BreathPhase.recovery => (
        t('Einatmen & halten', 'Breathe in & hold'),
        t(
          'Bis zu 15 Sekunden halten. Du kannst früher loslassen.',
          'Hold for up to 15 seconds. Let go sooner if needed.',
        ),
      ),
      BreathPhase.rest => (
        t('Normal atmen', 'Breathe normally'),
        b.round < b.rounds
            ? t(
                'Lass los. Gleich beginnt Runde ${b.round + 1}.',
                'Let go. Round ${b.round + 1} starts in a moment.',
              )
            : t(
                'Lass los und spüre in Ruhe nach.',
                'Let go. Take a moment to notice how you feel.',
              ),
      ),
      _ => (
        t('Ankommen', 'Settle in'),
        t(
          'Sitze oder liege bequem. Entspanne deine Schultern.',
          'Sit or lie down comfortably. Relax your shoulders.',
        ),
      ),
    };
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) return;
      if (!ended) {
        widget.onFinish();
      } else if (widget.pendingSave && widget.error != null) {
        widget.onDiscard?.call();
      }
    },
    child: Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final split = box.maxWidth >= 520 && box.maxHeight < 480;
            final inset =
                split || MediaQuery.textScalerOf(context).scale(16) > 22
                ? 10.0
                : nordicPageInset;
            final controls = ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: split ? box.maxHeight : box.maxHeight * .6,
                maxWidth: split ? box.maxWidth * .42 : nordicPageWidth,
              ),
              child: SingleChildScrollView(
                primary: false,
                padding: EdgeInsets.fromLTRB(inset, 8, inset, 16),
                child: _controls(context),
              ),
            );
            final body = Expanded(child: LayoutBuilder(builder: _body));
            if (split) return Row(children: [body, controls]);
            return Column(children: [body, controls]);
          },
        ),
      ),
    ),
  );

  Widget _body(BuildContext context, BoxConstraints box) {
    final colors = Theme.of(context).colorScheme;
    final scaler = MediaQuery.textScalerOf(context);
    final scaled = scaler.scale(16);
    final compact = box.maxHeight < 570 || scaled > 22;
    final tight = box.maxHeight < 360 || (box.maxHeight < 530 && scaled > 20);
    final width = math.min(box.maxWidth, nordicPageWidth);
    final gap = tight
        ? 12.0
        : compact
        ? 16.0
        : (box.maxHeight * .059).clamp(24.0, 60.0);
    final (phase, subtitle) = guidance;
    // At fast tempos a full sentence would still be speaking at the next
    // breath. Announce only the direction, with the extra detail on demand.
    final brief =
        !stopped &&
        (b.phase == BreathPhase.inhale ||
            (b.phase == BreathPhase.exhale && !b.isFinalExhale));
    final subtitleSize = tight
        ? 14.0
        : compact
        ? 15.0
        : 17.0;
    final titleSize = tight
        ? 22.0
        : compact
        ? 28.0
        : width < 350
        ? 32.0
        : 38.0;
    final inset = compact ? 16.0 : nordicPageInset;
    // Leave room for both lines of guidance and the optional time toggle.
    // The timer remains usable without the halo in very small viewports.
    final available =
        box.maxHeight -
        (compact ? 92.0 : 132.0) -
        gap * 1.8 -
        scaler.scale(titleSize) * 1.15 -
        scaler.scale(subtitleSize) * 2.8 -
        (holding ? 56.0 : 0.0) -
        (widget.heartRate != null || stopped ? 48.0 : 0.0);
    final diameter = math.min(available, math.min(width - inset * 2, 380.0));
    final title = MorphText(
      phase,
      style: TextStyle(
        fontFamily: 'Manrope',
        fontSize: titleSize,
        height: 1.15,
        fontWeight: FontWeight.w700,
        letterSpacing: -.85,
        color: colors.onSurface,
      ),
    );
    return SingleChildScrollView(
      child: Center(
        child: SizedBox(
          width: width,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: inset,
              vertical: compact ? 8 : 20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(context, tight),
                if (widget.error != null)
                  Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        widget.error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: colors.error),
                      ),
                    ),
                  ),
                // The whole guidance area is a generous target for people
                // breathing with their eyes closed. Keep one accessible action.
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: holding ? widget.onBreatheAgain : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: gap),
                      Semantics(
                        container: true,
                        liveRegion: true,
                        excludeSemantics: true,
                        label: brief ? phase : '$phase. $subtitle',
                        child: tight
                            ? FittedBox(fit: BoxFit.scaleDown, child: title)
                            : title,
                      ),
                      SizedBox(height: compact ? 6 : 12),
                      Semantics(
                        excludeSemantics: true,
                        label: brief ? subtitle : null,
                        child: ConstrainedBox(
                          // Keep the dial still when guidance wraps onto a
                          // second line between inhale and exhale.
                          constraints: BoxConstraints(
                            minHeight: tight
                                ? 0
                                : scaler.scale(subtitleSize) * 2.8,
                          ),
                          child: MorphText(
                            subtitle,
                            style: TextStyle(
                              fontSize: subtitleSize,
                              height: 1.4,
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: tight ? 8 : gap * .45),
                      _counter(context, compact, tight, diameter),
                      SizedBox(height: gap * .35),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, bool tight) {
    final colors = Theme.of(context).colorScheme;
    final pulse = widget.heartRate;
    final timestamp = pulse?['sentAt'];
    final fresh =
        pulse != null &&
        timestamp is num &&
        (DateTime.now().millisecondsSinceEpoch - timestamp).abs() < 30000;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${t('Runde', 'Round')} ${b.round} / ${b.rounds}',
                  semanticsLabel: t(
                    'Runde ${b.round} von ${b.rounds}',
                    'Round ${b.round} of ${b.rounds}',
                  ),
                  style: const TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 18,
                    letterSpacing: -.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: math.min(144.0, b.rounds * 40.0),
                ),
                child: Row(
                  children: [
                    for (int i = 1; i <= b.rounds; i++) ...[
                      if (i > 1) const SizedBox(width: 4),
                      Expanded(
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color: i == b.round
                                ? sun
                                : colors.primary.withValues(
                                    alpha: i < b.round ? 1 : .22,
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!widget.coldActive &&
                  !ended &&
                  (fresh || (b.paused && !tight))) ...[
                const SizedBox(height: 8),
                Text(
                  fresh
                      ? (pulse['bpm'] == null
                            ? t('♥ Warte auf Pulssignal', '♥ Waiting for pulse')
                            : '♥ ${pulse['bpm']} bpm')
                      : t(
                          'Für Pulswerte starte die Atemübung auf der Uhr.',
                          'Start breathing on your watch to see your pulse.',
                        ),
                  style: TextStyle(
                    fontSize: 14,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (!ended && !widget.coldActive) ...[
          if (holding && tight) ...[
            const SizedBox(width: 8),
            NordicIconButton(
              tooltip: _holdLabel,
              onPressed: _toggleHoldTime,
              icon: Icon(_holdIcon),
            ),
          ],
          const SizedBox(width: 12),
          NordicIconButton(
            tooltip: widget.voice
                ? t('Ton ausschalten', 'Mute audio')
                : t('Ton einschalten', 'Enable audio'),
            onPressed: widget.onToggleVoice,
            iconSize: 26,
            icon: Icon(
              widget.voice ? Icons.volume_up_rounded : Icons.volume_off_rounded,
            ),
          ),
        ],
      ],
    );
  }

  void _toggleHoldTime() => setState(() => showHoldTime = !showHoldTime);
  String get _holdLabel => showHoldTime
      ? t('Zeit ausblenden', 'Hide time')
      : t('Zeit anzeigen', 'Show time');
  IconData get _holdIcon =>
      showHoldTime ? Icons.visibility_off_rounded : Icons.visibility_rounded;

  Widget _counter(
    BuildContext context,
    bool compact,
    bool tight,
    double diameter,
  ) {
    final colors = Theme.of(context).colorScheme;
    final cyclic =
        !stopped &&
        (b.phase == BreathPhase.inhale || b.phase == BreathPhase.exhale);
    final remaining = ((b.phaseLimit ?? 0) - b.phaseMs + 999) ~/ 1000;
    String unit(int seconds) =>
        seconds == 1 ? t('Sekunde', 'Second') : t('Sekunden', 'Seconds');
    final (value, label) = stopped
        ? (durationLabel(b.totalMs), t('Aktive Zeit', 'Active time'))
        : cyclic
        ? ('${b.breath} / ${b.breaths}', t('Atemzüge', 'Breaths'))
        : b.phaseLimit == null
        ? (durationLabel(b.phaseMs), t('Atemhaltezeit', 'Breath-hold time'))
        : ('$remaining', unit(remaining));
    final seconds = (stopped ? b.totalMs : b.phaseMs) ~/ 1000;
    final spoken = cyclic
        ? t(
            'Atemzug ${b.breath} von ${b.breaths}',
            'Breath ${b.breath} of ${b.breaths}',
          )
        : stopped || holding
        ? '$label, $seconds ${unit(seconds)}'
        : '$value $label';
    final dial =
        !tight &&
        !widget.coldActive &&
        MediaQuery.textScalerOf(context).scale(16) <= 22 &&
        diameter >= 210;
    final size = dial
        ? diameter * (cyclic ? .165 : .202)
        : compact
        ? 56.0
        : 76.0;
    final hidden = holding && !showHoldTime;
    final number = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: size * 1.2,
          child: hidden
              ? Icon(Icons.air_rounded, size: size, color: colors.primary)
              : Semantics(
                  container: true,
                  excludeSemantics: true,
                  label: spoken,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MorphText(
                      value,
                      key: const Key('breathing-counter'),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: size,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        fontWeight: FontWeight.w700,
                        height: 1.12,
                        letterSpacing: -1.6,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                ),
        ),
        if (dial && !hidden) const SizedBox(height: 4),
        if (!hidden &&
            !(tight && MediaQuery.textScalerOf(context).scale(16) > 26))
          ExcludeSemantics(
            child: MorphText(
              label,
              style: TextStyle(
                fontSize: dial ? 15 : 16,
                fontWeight: FontWeight.w600,
                letterSpacing: .2,
                color: dial
                    ? colors.onSurface.withValues(alpha: .84)
                    : colors.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
    return Column(
      children: [
        if (dial)
          SizedBox.square(
            dimension: diameter,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: _BreathDial(session: b, cyclic: cyclic),
                ),
                SizedBox(
                  width: diameter * .56,
                  height: diameter * .51,
                  child: FittedBox(fit: BoxFit.scaleDown, child: number),
                ),
              ],
            ),
          )
        else
          number,
        if (holding && !tight)
          NordicLink(
            onTap: _toggleHoldTime,
            icon: _holdIcon,
            label: _holdLabel,
          ),
      ],
    );
  }

  Widget _controls(BuildContext context) {
    if (ended) {
      if (widget.error == null || !widget.pendingSave) {
        return Text(
          t('Wird gespeichert …', 'Saving …'),
          textAlign: TextAlign.center,
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SunButton(
            label: t('Erneut speichern', 'Retry save'),
            icon: Icons.refresh_rounded,
            onPressed: widget.onRetry,
          ),
          if (widget.onDiscard != null) ...[
            const SizedBox(height: 8),
            NordicButton(
              tone: NordicTone.petrol,
              onPressed: widget.onDiscard,
              child: Text(
                t('Ohne Speichern verlassen', 'Leave without saving'),
              ),
            ),
          ],
        ],
      );
    }
    if (widget.coldActive) {
      return SunButton(
        icon: Icons.stop_rounded,
        label: t('Beenden', 'Finish'),
        onPressed: widget.onFinish,
      );
    }
    final startHold = b.isFinalExhale && widget.onStartHold != null;
    final primary =
        !b.paused && (startHold || holding || b.phase == BreathPhase.recovery);
    final large =
        MediaQuery.sizeOf(context).height >= 600 &&
        MediaQuery.textScalerOf(context).scale(16) < 22;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (primary) ...[
          SunButton(
            key: ValueKey(b.phase),
            large: large,
            height: large ? 80 : 56,
            icon: Icons.air_rounded,
            label: startHold
                ? t('Atempause starten', 'Start breath hold')
                : holding
                ? t('Ich atme wieder', 'I am breathing again')
                : t('Jetzt ausatmen', 'Exhale now'),
            onPressed: startHold
                ? widget.onStartHold
                : holding
                ? widget.onBreatheAgain
                : widget.onExhale,
          ),
          const SizedBox(height: 12),
        ],
        LayoutBuilder(
          builder: (context, box) {
            final narrow = box.maxWidth < 238;
            final resumeLabel = b.paused
                ? t('Fortsetzen', 'Resume')
                : t('Pause', 'Pause');
            final finishLabel = t('Beenden', 'Finish');
            final pause = NordicButton.icon(
              height: 48,
              padding: const EdgeInsets.all(10),
              tone: b.paused ? NordicTone.sun : NordicTone.ice,
              icon: Icon(
                b.paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                size: 20,
              ),
              label: FittedBox(fit: BoxFit.scaleDown, child: Text(resumeLabel)),
              onPressed: widget.onTogglePause,
            );
            final finish = NordicButton.icon(
              height: 48,
              tone: NordicTone.petrol,
              padding: const EdgeInsets.all(10),
              icon: const Icon(Icons.stop_rounded, size: 20),
              label: FittedBox(fit: BoxFit.scaleDown, child: Text(finishLabel)),
              onPressed: widget.onFinish,
            );
            return narrow
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [pause, const SizedBox(height: 8), finish],
                  )
                : Row(
                    children: [
                      Expanded(child: pause),
                      const SizedBox(width: 12),
                      Expanded(child: finish),
                    ],
                  );
          },
        ),
      ],
    );
  }
}

/// The breathing surface expands in sync with the guide. Only counted breaths
/// get marks on the rim. An open-ended hold never suggests a target.
class _BreathDial extends StatelessWidget {
  const _BreathDial({required this.session, required this.cyclic});
  final BreathingSession session;
  final bool cyclic;

  double get _expansion {
    final phase = session.phase;
    if (session.paused || phase == BreathPhase.done) return .5;
    final limit = session.phaseLimit;
    final progress = limit == null ? 0.0 : session.phaseMs / limit;
    final fraction = switch (phase) {
      BreathPhase.inhale => progress,
      BreathPhase.exhale => 1.0 - progress,
      BreathPhase.recovery => (session.phaseMs / 1200).clamp(0.0, 1.0),
      BreathPhase.rest => 1.0 - progress,
      _ => 0.0,
    };
    return Curves.easeInOutSine.transform(fraction.clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: reduced ? .55 : _expansion),
        duration: reduced || session.paused
            ? Duration.zero
            : const Duration(milliseconds: 200),
        builder: (context, amount, _) => CustomPaint(
          painter: _BreathDialPainter(
            expansion: amount,
            dark: dark,
            breath: cyclic ? session.breath : 0,
            count: session.breaths,
          ),
        ),
      ),
    );
  }
}

class _BreathDialPainter extends CustomPainter {
  const _BreathDialPainter({
    required this.expansion,
    required this.dark,
    required this.breath,
    required this.count,
  });
  final double expansion;
  final bool dark;
  final int breath, count;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final rim = radius * .92;
    final aqua = dark ? const Color(0xFF8DF6F1) : const Color(0xFF087E91);
    final ice = dark ? const Color(0xFFBCFBFF) : Colors.white;
    final tint = dark ? const Color(0xFF26CFDA) : const Color(0xFF53C4D0);
    final body = radius * (.715 + .16 * expansion);

    // The soft falloff is drawn with the disc, without a full-frame blur.
    final fill = Paint();
    void glow(Offset at, double r, List<Color> colors, List<double> stops) {
      fill.shader = RadialGradient(
        colors: colors,
        stops: stops,
      ).createShader(Rect.fromCircle(center: at, radius: r));
      canvas.drawCircle(at, r, fill);
    }

    glow(
      center,
      radius,
      [
        tint.withValues(alpha: .02),
        tint.withValues(alpha: .07),
        tint.withValues(alpha: dark ? .19 : .23),
        tint.withValues(alpha: 0),
      ],
      [0.0, .54, body / radius, 1.0],
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    void ring(double r, double alpha, double width) {
      line
        ..color = aqua.withValues(alpha: alpha)
        ..strokeWidth = width;
      canvas.drawCircle(center, r, line);
    }

    ring(rim, .22, .9);
    ring((rim + body) / 2, .17, .7);
    final bounds = Rect.fromCircle(center: center, radius: body);
    fill.shader = RadialGradient(
      center: const Alignment(-.1, -.22),
      radius: .64,
      colors: dark
          ? const [
              Color(0xFF0A2637),
              Color(0xFF0C3546),
              Color(0xFF11576D),
              Color(0xFF2BB7BA),
            ]
          : const [
              Color(0xFFF9FEFF),
              Color(0xFFE6F7FA),
              Color(0xFFA8E5ED),
              Color(0xFF79CDD9),
            ],
      stops: const [0, .47, .77, 1],
    ).createShader(bounds);
    canvas.drawCircle(center, body, fill);
    // Opposing glints lend the water's edge depth as it expands.
    line
      ..color = Colors.white
      ..shader = SweepGradient(
        colors: [
          aqua.withValues(alpha: .1),
          ice.withValues(alpha: .88),
          aqua.withValues(alpha: .08),
          ice.withValues(alpha: .99),
          aqua.withValues(alpha: .1),
        ],
        stops: const [0, .17, .4, .64, 1],
      ).createShader(bounds)
      ..strokeWidth = 1.8;
    canvas.drawCircle(center, body, line);
    line.shader = null;
    ring(body * .955, .2, .7);

    if (breath == 0 || count == 0) return;
    final step = 2 * math.pi / count;
    if (breath > 1) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: rim),
        -math.pi / 2,
        step * (breath - 1),
        false,
        line
          ..color = aqua.withValues(alpha: .64)
          ..strokeWidth = 1.6,
      );
    }
    Offset ray(int i, double distance) =>
        center + Offset.fromDirection(step * i - math.pi / 2, distance);
    for (var i = 0; i < count; i++) {
      if (i == breath - 1) continue;
      line
        ..strokeWidth = i % 5 == 0 ? 1.8 : 1.3
        ..color = aqua.withValues(alpha: i < breath ? .96 : .48);
      canvas.drawLine(
        ray(i, rim + 3),
        ray(i, rim + (i % 5 == 0 ? 9 : 6)),
        line,
      );
    }
    final point = ray(breath - 1, rim);
    glow(
      point,
      16,
      [sun.withValues(alpha: .65), sun.withValues(alpha: 0)],
      [0, 1],
    );
    glow(point, 6, const [Color(0xFFFFDB93), Color(0xFFFF8C32)], [0, 1]);
  }

  @override
  bool shouldRepaint(_BreathDialPainter old) =>
      expansion != old.expansion ||
      dark != old.dark ||
      breath != old.breath ||
      count != old.count;
}

/// Soft shape/size interpolation between changing labels and timer values.
class MorphText extends StatelessWidget {
  const MorphText(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.center,
  });
  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  @override
  Widget build(BuildContext context) {
    final current = Text(
      text,
      key: ValueKey(text),
      textAlign: textAlign,
      style: style,
    );
    if (MediaQuery.disableAnimationsOf(context)) return current;
    const duration = Duration(milliseconds: 320);
    return AnimatedSize(
      duration: duration,
      curve: Curves.easeInOutCubic,
      alignment: Alignment.center,
      child: AnimatedSwitcher(
        duration: duration,
        reverseDuration: duration,
        switchInCurve: Curves.easeInOutCubic,
        switchOutCurve: Curves.easeInOutCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: .94, end: 1).animate(animation),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, .045),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
        ),
        child: current,
      ),
    );
  }
}
