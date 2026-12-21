import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'nordic.dart';

/// Null means cancel, zero means start now. A lead-in is offered for cold
/// recording so that the phone can be put somewhere dry before the timer runs.
class TrainingSafety extends StatefulWidget {
  const TrainingSafety({super.key, required this.language, required this.cold});
  final String language;
  final bool cold;
  @override
  State<TrainingSafety> createState() => _TrainingSafetyState();
}

class _TrainingSafetyState extends State<TrainingSafety> {
  bool delayed = false;
  String t(String de, String en) => widget.language == 'de' ? de : en;

  @override
  Widget build(BuildContext context) {
    final cold = widget.cold;
    final theme = Theme.of(context);
    final items = cold
        ? [
            (
              Icons.air_rounded,
              t(
                'Trenne Atmung und Kälte zeitlich. Im und am Wasser normal atmen. Keine Atemübungen, nie die Luft anhalten.',
                'Keep breathwork and cold exposure separate. Breathe normally in and near water. Never do breathwork or hold your breath there.',
              ),
            ),
            (
              Icons.people_alt_outlined,
              t(
                'Eisbad nur mit Begleitung. Bei Unwohlsein sofort aufhören. Puls und Timer sind keine Sicherheitssignale.',
                'Never ice bathe alone. Stop if unwell. Heart rate and timers cannot tell you if it is safe to continue.',
              ),
            ),
          ]
        : [
            (
              Icons.chair_outlined,
              t(
                'Setz oder leg dich an einen sicheren, trockenen Ort. Eine Ohnmacht ist möglich. Nie im Stehen, beim Fahren, im oder am Wasser oder in der Dusche üben.',
                'Sit or lie down somewhere safe and dry. You may faint. Never practise standing up, driving, in or near water or in the shower.',
              ),
            ),
            (
              Icons.air_rounded,
              t(
                'Atme beim ersten Atemimpuls wieder ein. Brich bei Unwohlsein ab.',
                'Breathe in at the first urge. Stop if you feel unwell.',
              ),
            ),
          ];
    items.add((
      Icons.health_and_safety_outlined,
      t(
        'Nicht in der Schwangerschaft, bei Epilepsie, Herzkrankheiten oder Bluthochdruck üben. Bei Vorerkrankungen vorab ärztlich abklären.',
        'Avoid during pregnancy or with epilepsy, heart disease or high blood pressure. Seek medical advice first for any health condition.',
      ),
    ));
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      backgroundColor: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          cold
                              ? t('Sicher in die Kälte', 'Cold exposure safety')
                              : t('Sicher atmen', 'Breathe safely'),
                          style: theme.textTheme.headlineMedium,
                        ),
                      ),
                      for (final (icon, text) in items) ...[
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                icon,
                                color: theme.colorScheme.primary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                text,
                                style: theme.textTheme.bodyMedium!.copyWith(
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (cold) ...[
                        const Divider(height: 24),
                        SwitchListTile(
                          value: delayed,
                          onChanged: (value) => setState(() => delayed = value),
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            t('10 Sekunden Vorlauf', '10-second lead-in'),
                          ),
                          subtitle: Text(
                            t(
                              'Zeit, das Telefon trocken abzulegen.',
                              'Time to put your phone somewhere dry.',
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: NordicButton(
                      height: 48,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(t('Zurück', 'Back')),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 6,
                    child: NordicButton(
                      height: 48,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      tone: NordicTone.sun,
                      onPressed: () => Navigator.pop(context, delayed ? 10 : 0),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(t('Verstanden', 'Understood')),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ColdLeadIn extends StatefulWidget {
  const ColdLeadIn({
    super.key,
    required this.language,
    required this.seconds,
    required this.haptics,
  });
  final int seconds;
  final String language;
  final bool haptics;
  @override
  State<ColdLeadIn> createState() => _ColdLeadInState();
}

class _ColdLeadInState extends State<ColdLeadIn> with WidgetsBindingObserver {
  late final Timer timer;
  late int left = widget.seconds;
  bool closing = false;
  String t(String de, String en) => widget.language == 'de' ? de : en;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(seconds: 1), (tick) {
      if (!mounted || closing) return;
      setState(() => left = widget.seconds - tick.tick);
      if (left <= 0) {
        if (widget.haptics) HapticFeedback.mediumImpact();
        close(true);
      }
    });
  }

  void close(bool start) {
    if (closing || !mounted || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    closing = true;
    timer.cancel();
    Navigator.pop(context, start);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A background countdown must never start a foreground service.
    if (state != AppLifecycleState.resumed) close(false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(22),
      backgroundColor: theme.colorScheme.surface,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              t('Timer startet in', 'Timer starts in'),
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            Text(
              '$left',
              style: theme.textTheme.headlineLarge!.copyWith(fontSize: 64),
            ),
            Text(
              t(
                'Telefon trocken ablegen. Ganz normal weiteratmen.',
                'Leave your phone somewhere dry. Keep breathing normally.',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            NordicButton(
              onPressed: () => close(false),
              child: Text(t('Abbrechen', 'Cancel')),
            ),
          ],
        ),
      ),
    );
  }
}
