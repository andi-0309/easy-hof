import 'package:flutter/material.dart';

import 'nordic.dart';

enum RhythmAudio {
  sounds('Atemgeräusche', 'Breath sounds'),
  spoken('Gesprochener Rhythmus', 'Spoken rhythm'),
  phases('Nur Phasenwechsel', 'Phase changes only');

  const RhythmAudio(this.de, this.en);
  final String de, en;
  String label(String language) => language == 'de' ? de : en;
}

class GuidanceControl extends StatelessWidget {
  const GuidanceControl({
    super.key,
    required this.language,
    required this.enabled,
    required this.audio,
    required this.onChange,
  });
  final String language;
  final bool enabled;
  final RhythmAudio audio;
  final void Function(bool enabled, RhythmAudio audio) onChange;

  @override
  Widget build(BuildContext context) {
    final de = language == 'de';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            de ? 'Sprachführung' : 'Voice guidance',
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          subtitle: Text(
            enabled
                ? (de
                      ? 'Phasenwechsel werden angesagt.'
                      : 'Phase changes are announced.')
                : (de ? 'Ton aus' : 'Sound off'),
            style: Theme.of(context).textTheme.bodySmall!.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          value: enabled,
          onChanged: (v) => onChange(v, audio),
        ),
        if (enabled)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: NordicDropdown<RhythmAudio>(
              value: audio,
              items: [
                for (final option in RhythmAudio.values)
                  DropdownMenuItem(
                    value: option,
                    child: Text(option.label(language)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) onChange(true, value);
              },
            ),
          ),
      ],
    );
  }
}

class BreathingSetup extends StatelessWidget {
  const BreathingSetup({
    super.key,
    required this.language,
    required this.rounds,
    required this.breaths,
    required this.pace,
    required this.guidance,
    required this.onRhythm,
    required this.onGuide,
    required this.coldActive,
  });
  final String language;
  final int rounds, breaths, pace;
  final bool coldActive;
  final GuidanceControl guidance;
  final void Function(int rounds, int breaths, int pace) onRhythm;
  final VoidCallback onGuide;
  String t(String de, String en) => language == 'de' ? de : en;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final classic = breaths == 30 && (rounds == 3 || rounds == 4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NordicCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const NordicSymbol(Icons.air_rounded, size: 40),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t('Dein Rhythmus', 'Your rhythm'),
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              NordicSegmented<int>(
                segments: const [
                  ButtonSegment(value: 3, label: Text('3 × 30')),
                  ButtonSegment(value: 4, label: Text('4 × 30')),
                ],
                selected: classic ? {rounds} : {},
                onSelectionChanged: (v) => onRhythm(v.first, 30, pace),
              ),
              const SizedBox(height: 10),
              NordicStepper(
                language: language,
                label: t('Runden', 'Rounds'),
                value: rounds,
                minimum: 1,
                maximum: 10,
                onChanged: (v) => onRhythm(v, breaths, pace),
              ),
              NordicStepper(
                language: language,
                label: t('Atemzüge pro Runde', 'Breaths per round'),
                value: breaths,
                minimum: 10,
                maximum: 60,
                step: 5,
                onChanged: (v) => onRhythm(rounds, v, pace),
              ),
              const SizedBox(height: 8),
              Text(
                t('Ein- und Ausatmen zusammen', 'Inhale and exhale combined'),
                style: theme.textTheme.bodyMedium!.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              NordicSegmented<int>(
                segments: [
                  for (final seconds in [4, 6, 8])
                    ButtonSegment(value: seconds, label: Text('$seconds s')),
                ],
                selected: {pace},
                onSelectionChanged: (v) => onRhythm(rounds, breaths, v.first),
              ),
              const Divider(height: 26),
              guidance,
            ],
          ),
        ),
        NordicCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                coldActive
                    ? t(
                        'Beende zuerst das Kältetraining.',
                        'Finish cold training first.',
                      )
                    : t(
                        'Atme tief ein und lass locker aus. Nach dem letzten Ausatmen hältst du nur bis zum Atemimpuls. Es gibt keine Zielzeit.',
                        'Inhale deeply and release gently. After the last exhale, pause only until you feel the urge to breathe. There is no target time.',
                      ),
              ),
              NordicLink(
                icon: Icons.menu_book_rounded,
                label: t('Eine Runde erklärt', 'How a round works'),
                onTap: onGuide,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
