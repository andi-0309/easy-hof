import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'breathing.dart';
import 'fjord_scene.dart';
import 'nordic.dart';
import 'platform.dart';

enum Intention {
  presence(
    Icons.spa_outlined,
    'Im Moment bleiben',
    'Stay present',
    'Wenn ich abschweife, kehre ich zu meinem Atem zurück.',
    'When my mind wanders, I come back to my breath.',
  ),
  boundaries(
    Icons.favorite_border_rounded,
    'Grenzen achten',
    'Respect my limits',
    'Ich achte auf die Signale meines Körpers und höre rechtzeitig auf.',
    'I notice the signals from my body and stop when I need to.',
  ),
  consistency(
    Icons.wb_twilight_rounded,
    'Dranbleiben',
    'Make time',
    'Ich reserviere einen ruhigen Moment in meinem Alltag.',
    'I make a little space for quiet in my day.',
  );

  const Intention(
    this.icon,
    this._de,
    this._en,
    this._phraseDe,
    this._phraseEn,
  );
  final IconData icon;
  final String _de, _en, _phraseDe, _phraseEn;
  String title(String language) => language == 'de' ? _de : _en;
  String phrase(String language) => language == 'de' ? _phraseDe : _phraseEn;
}

String localDay(DateTime date) =>
    DateUtils.dateOnly(date.toLocal()).toIso8601String().split('T').first;

class DailyFocus extends StatefulWidget {
  const DailyFocus({
    super.key,
    required this.language,
    required this.haptics,
    this.initial,
  });
  final String language;
  final bool haptics;
  final Intention? initial;
  @override
  State<DailyFocus> createState() => _DailyFocusState();
}

class _DailyFocusState extends State<DailyFocus> with WidgetsBindingObserver {
  late Intention choice = widget.initial ?? Intention.presence;
  Timer? timer;
  int? remaining;
  String t(String de, String en) => widget.language == 'de' ? de : en;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && timer != null) pause();
  }

  Future<void> screen(bool enabled) async {
    try {
      await Device.call('keepScreen', {'enabled': enabled});
    } on PlatformException {
      // The timer is usable even on devices without screen control.
    }
  }

  void play() {
    if (timer != null) return;
    screen(true);
    setState(() {
      final start = remaining ??= 60;
      timer = Timer.periodic(const Duration(seconds: 1), (tick) {
        if (!mounted) return;
        setState(() => remaining = (start - tick.tick).clamp(0, 60));
        if (remaining == 0) {
          pause();
          if (widget.haptics) HapticFeedback.mediumImpact();
        }
      });
    });
  }

  void pause() {
    timer?.cancel();
    setState(() => timer = null);
    screen(false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (timer != null) {
      timer!.cancel();
      screen(false);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final seconds = remaining;
    final active = timer != null;
    final done = seconds == 0;
    final message = switch (seconds) {
      null => t('Was ist dir heute wichtig?', 'What matters to you today?'),
      0 => t('Dein Vorsatz für heute', 'Your intention for today'),
      > 40 => t(
        'Spüre den Boden unter dir. Lass die Schultern sinken.',
        'Feel the ground beneath you. Let your shoulders relax.',
      ),
      > 20 => t(
        'Atme ganz natürlich. Nimm wahr, was du gerade spürst.',
        'Breathe naturally. Notice what you feel right now.',
      ),
      _ => choice.phrase(widget.language),
    };
    return Scaffold(
      appBar: NordicAppBar(
        title: Text(
          t('Fokus für heute', 'Daily focus'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: nordicPageWidth),
            child: ListView(
              key: ValueKey(seconds == null),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                if (seconds == null) ...[
                  if (MediaQuery.sizeOf(context).height >= 790 &&
                      MediaQuery.textScalerOf(context).scale(16) <= 18) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: SizedBox(
                        height: (MediaQuery.sizeOf(context).height - 700).clamp(
                          110.0,
                          204.0,
                        ),
                        child: const FjordScene(sunrise: 0),
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],
                  Text(message, style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Text(
                    t(
                      'Wähle einen Vorsatz und nimm dir eine ruhige Minute. Atme dabei ganz normal.',
                      'Choose an intention and take a quiet minute. Breathe naturally throughout.',
                    ),
                  ),
                  const SizedBox(height: 8),
                  NordicCard(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      children: [
                        for (final intention in Intention.values)
                          Semantics(
                            selected: choice == intention,
                            child: AnimatedContainer(
                              duration: Duration(
                                milliseconds:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? 0
                                    : 180,
                              ),
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: choice == intention
                                    ? theme.colorScheme.primaryContainer
                                          .withValues(alpha: .7)
                                    : null,
                                border: Border.all(
                                  color: choice == intention
                                      ? theme.colorScheme.primary
                                      : Colors.transparent,
                                  width: 1.5,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: NordicRow(
                                title: intention.title(widget.language),
                                subtitle: intention.phrase(widget.language),
                                icon: intention.icon,
                                warm: intention == choice,
                                onTap: () => setState(() => choice = intention),
                                trailing: intention == choice
                                    ? Icons.check_circle_rounded
                                    : Icons.circle_outlined,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SunButton(
                    onPressed: play,
                    label: t('Fokusminute starten', 'Start focus minute'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t(
                      'Der heutige Vorsatz bleibt auf diesem Telefon.',
                      'Today’s intention stays on this phone.',
                    ),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ] else ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: SizedBox(
                      height: (MediaQuery.sizeOf(context).height * .27).clamp(
                        132.0,
                        268.0,
                      ),
                      child: FjordScene(sunrise: 1 - seconds / 60),
                    ),
                  ),
                  NordicCard(
                    child: Column(
                      children: [
                        if (!done) ...[
                          Text(
                            durationLabel(seconds * 1000),
                            style: theme.textTheme.headlineLarge!.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              fontSize: 52,
                            ),
                          ),
                          const SizedBox(height: 12),
                          LinearProgressIndicator(
                            value: 1 - seconds / 60,
                            color: sun,
                            backgroundColor: theme.colorScheme.primaryContainer,
                            minHeight: 6,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          const SizedBox(height: 20),
                        ] else ...[
                          NordicSymbol(choice.icon, warm: true, size: 56),
                          const SizedBox(height: 12),
                        ],
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            message,
                            style: theme.textTheme.titleLarge,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        if (done) ...[
                          const SizedBox(height: 10),
                          Text(
                            choice.phrase(widget.language),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          child: SunButton(
                            icon: done
                                ? Icons.check_rounded
                                : active
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            onPressed: done
                                ? () => Navigator.pop(context, choice)
                                : active
                                ? pause
                                : play,
                            label: done
                                ? t('Vorsatz übernehmen', 'Set intention')
                                : active
                                ? t('Pause', 'Pause')
                                : t('Fortsetzen', 'Resume'),
                          ),
                        ),
                        if (!done)
                          NordicLink(
                            icon: Icons.refresh_rounded,
                            label: t('Neu wählen', 'Choose again'),
                            onTap: () {
                              pause();
                              setState(() => remaining = null);
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
