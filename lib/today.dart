import 'package:flutter/material.dart';

import 'breathing.dart';
import 'fjord_scene.dart';
import 'nordic.dart';

/// Only completed entries on the local calendar day count towards today's view.
class PracticeToday {
  const PracticeToday({this.breathingMs = 0, this.coldMs = 0});

  factory PracticeToday.from(
    List<Map<String, dynamic>> sessions,
    DateTime now,
  ) {
    var breathing = 0, cold = 0;
    for (final session in sessions) {
      final at = DateTime.tryParse(
        session['startedAt']?.toString() ?? '',
      )?.toLocal();
      if (session['interrupted'] == true ||
          session['deleted'] == true ||
          at == null ||
          !DateUtils.isSameDay(now, at)) {
        continue;
      }
      final duration = (session['durationMs'] as num?)?.toInt() ?? 0;
      if (duration <= 0) continue;
      switch (session['kind']) {
        case 'breathing':
          breathing += duration;
        case 'shower':
        case 'bath':
          cold += duration;
      }
    }
    return PracticeToday(breathingMs: breathing, coldMs: cold);
  }
  final int breathingMs, coldMs;
}

class TodayView extends StatelessWidget {
  const TodayView({
    super.key,
    required this.language,
    required this.now,
    required this.summary,
    required this.rounds,
    required this.breaths,
    required this.voice,
    required this.focus,
    required this.onBreathe,
    required this.onEdit,
    required this.onCold,
    required this.onFocus,
    required this.onGuide,
    required this.coldActive,
  });
  final String language;
  final DateTime now;
  final PracticeToday summary;
  final int rounds, breaths;
  final bool voice, coldActive;
  final String? focus;
  final VoidCallback? onBreathe, onFocus;
  final VoidCallback onEdit, onCold, onGuide;
  String t(String de, String en) => language == 'de' ? de : en;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final sideways =
        size.width > size.height && size.height < 500 && size.width >= 520;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 22;
    final hasBreathed = summary.breathingMs > 0;
    final hasCold = summary.coldMs > 0;
    final extraLine = hasBreathed || !voice || coldActive;
    final rhythm =
        "$rounds ${rounds == 1 ? t('Runde', 'round') : t('Runden', 'rounds')} · $breaths ${t('Atemzüge', 'breaths')}";
    final completed = t('Heute geübt', 'Practised today');

    final headline = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            MaterialLocalizations.of(context)
                .formatFullDate(now)
                .replaceFirst(RegExp(r',?\s+\d{4}$'), '')
                .toUpperCase(),
            style: theme.textTheme.labelLarge!.copyWith(
              fontSize: 12,
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          header: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              t('Deine Routine', 'Your routine'),
              style: theme.textTheme.headlineLarge!.copyWith(
                fontSize: sideways
                    ? 24
                    : size.width > 425
                    ? 41
                    : 36,
                fontWeight: FontWeight.w800,
                height: 1.14,
                letterSpacing: -1.45,
              ),
            ),
          ),
        ),
      ],
    );
    final breathingCard = NordicCard(
      padding: sideways
          ? const EdgeInsets.fromLTRB(12, 8, 12, 12)
          : const EdgeInsets.fromLTRB(18, 10, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (sideways)
            Semantics(
              label: rhythm,
              child: NordicLink(
                onTap: onEdit,
                icon: hasBreathed ? Icons.check_rounded : Icons.edit_outlined,
                label: '${t('Atmen', 'Breathe')} · $rounds × $breaths',
              ),
            )
          else
            NordicRow(
              icon: Icons.air_rounded,
              title: t('Atemübung', 'Breathing'),
              subtitle: rhythm,
              trailing: Icons.edit_outlined,
              done: hasBreathed,
              onTap: onEdit,
            ),
          if (extraLine && (!sideways || coldActive))
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Text(
                coldActive
                    ? t(
                        'Beende zuerst das Kältetraining.',
                        'Finish cold training first.',
                      )
                    : [
                        if (hasBreathed)
                          '$completed · ${durationLabel(summary.breathingMs)}',
                        if (!voice) t('Ton aus', 'Sound off'),
                      ].join(' · '),
                style: theme.textTheme.bodySmall,
              ),
            ),
          SizedBox(height: sideways ? 4 : 9),
          SunButton(
            onPressed: onBreathe,
            label: t('Atmen starten', 'Start breathing'),
          ),
        ],
      ),
    );
    final cold = _PracticeTile(
      icon: Icons.ac_unit_rounded,
      title: t('Kältetraining', 'Cold exposure'),
      subtitle: coldActive
          ? t('Zum laufenden Timer', 'Return to timer')
          : hasCold
          ? '$completed · ${durationLabel(summary.coldMs)}'
          : t('Dusche oder Eisbad', 'Shower or ice bath'),
      onTap: onCold,
      done: hasCold,
    );
    final mindset = _PracticeTile(
      icon: Icons.wb_twilight_rounded,
      title: t('Fokus für heute', 'Daily focus'),
      subtitle:
          focus ??
          t('1 Minute für deinen Vorsatz', 'One minute to set an intention'),
      warm: true,
      done: focus != null,
      onTap: onFocus,
    );
    final compactHeader = sideways
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
                          child: headline,
                        ),
                        const SizedBox(height: 74, child: FjordScene()),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(flex: 3, child: breathingCard),
              ],
            ),
          )
        : null;
    final guide = Padding(
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 5),
      child: NordicLink(
        icon: Icons.menu_book_outlined,
        label: t('Die Wim-Hof-Methode', 'The Wim Hof Method'),
        onTap: onGuide,
      ),
    );
    // Allocate spare space to the fjord only after the actual controls,
    // type scale, system bars and any active-timer banner have taken their share.
    return LayoutBuilder(
      builder: (context, viewport) {
        final stackTiles = largeText || viewport.maxWidth < 346;
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: sideways ? 0 : viewport.maxHeight.clamp(0, 960),
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (compactHeader != null)
                      compactHeader
                    else ...[
                      Expanded(
                        child: _MorningSky(
                          headline: headline,
                          compact: largeText,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: breathingCard,
                      ),
                    ],
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: stackTiles
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [cold, mindset],
                            )
                          : IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: cold),
                                  const SizedBox(width: 14),
                                  Expanded(child: mindset),
                                ],
                              ),
                            ),
                    ),
                    guide,
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MorningSky extends StatelessWidget {
  const _MorningSky({required this.headline, required this.compact});
  final Widget headline;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(height: compact ? 184 : 203),
        Positioned.fill(
          bottom: -46,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(32),
            ),
            child: TweenAnimationBuilder<double>(
              duration: Duration(milliseconds: still ? 0 : 1400),
              curve: Curves.easeOutCubic,
              tween: Tween(begin: still ? 1 : 1.045, end: 1),
              builder: (context, value, child) => Transform.scale(
                scale: value,
                alignment: const Alignment(.3, .15),
                child: child,
              ),
              child: const FjordScene(hero: true),
            ),
          ),
        ),
        Positioned.fill(
          bottom: -46,
          child: FractionallySizedBox(
            heightFactor: .31,
            alignment: const Alignment(-1, -.84),
            child: Padding(
              padding: const EdgeInsets.only(left: 24, right: 32),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topLeft,
                child: headline,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PracticeTile extends StatelessWidget {
  const _PracticeTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    required this.done,
    this.warm = false,
  });
  final String title, subtitle;
  final IconData icon;
  final VoidCallback? onTap;
  final bool done, warm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final roomy = MediaQuery.sizeOf(context).width > 425;
    final inset = roomy ? 20.0 : 16.0;
    return NordicCard(
      padding: EdgeInsets.zero,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(26),
            child: Padding(
              padding: EdgeInsets.all(inset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      NordicSymbol(
                        done ? Icons.check_rounded : icon,
                        warm: warm,
                        size: roomy ? 48 : 42,
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 15,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                  SizedBox(height: roomy ? 18 : 12),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium!.copyWith(
                        fontSize: roomy ? 19 : 17,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall!.copyWith(
                      fontSize: roomy ? 14 : 13,
                      color: scheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
