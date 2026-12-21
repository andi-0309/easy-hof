import 'package:flutter/material.dart';

import 'breathing.dart';
import 'nordic.dart';

/// Review only a record that was accepted by the device store.
class SessionSummary extends StatelessWidget {
  const SessionSummary({
    super.key,
    required this.session,
    required this.language,
  });
  final Map<String, dynamic> session;
  final String language;
  String t(String de, String en) => language == 'de' ? de : en;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = session['kind'];
    final breath = type == 'breathing';
    final endedEarly = session['interrupted'] == true;
    final holds = (session['retentions'] as List? ?? const [])
        .whereType<num>()
        .toList();
    final duration = durationLabel((session['durationMs'] as num).toInt());
    final temp = session['temperature'] as num?;
    final name = switch (type) {
      'breathing' => t('Atemübung', 'Breathing'),
      'shower' => t('Dusche', 'Shower'),
      _ => t('Eisbad', 'Ice bath'),
    };
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: NordicSymbol(Icons.check_rounded, warm: true, size: 56),
            ),
            const SizedBox(height: 12),
            Semantics(
              header: true,
              child: Text(
                endedEarly
                    ? t('Einheit beendet', 'Session ended')
                    : t('Einheit gespeichert', 'Session saved'),
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              breath
                  ? t(
                      'Atme normal weiter. Bleib noch einige Minuten sitzen oder liegen und steh erst auf, wenn du dich wieder sicher fühlst.',
                      'Breathe normally. Stay seated or lying down for a few minutes. Wait until you feel steady before standing.',
                    )
                  : t(
                      'Trockne dich ab und wärme dich in Ruhe auf.',
                      'Dry off and give yourself time to warm up.',
                    ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            NordicCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(breath ? Icons.air_rounded : Icons.ac_unit_rounded),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(name, style: theme.textTheme.titleMedium),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            duration,
                            style: theme.textTheme.headlineMedium,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (!breath && temp != null)
                    Text('${t("Wasser", "Water")} · $temp °C'),
                  if (holds.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      t('Atempausen pro Runde', 'Breath holds by round'),
                      style: theme.textTheme.labelLarge,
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
                              color: theme.colorScheme.primaryContainer,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                              child: Text(
                                '${i + 1} · ${durationLabel(holds[i].toInt())}',
                                style: theme.textTheme.labelLarge!.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            SunButton(
              onPressed: () => Navigator.pop(context, false),
              icon: Icons.done_rounded,
              label: t('Fertig', 'Done'),
            ),
            NordicLink(
              icon: Icons.insights_rounded,
              label: t('Verlauf ansehen', 'View history'),
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
  }
}
