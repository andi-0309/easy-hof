import 'package:flutter/material.dart';

import 'nordic.dart';

enum GuideTopic { breathing, cold, focus }

class PracticeGuide extends StatefulWidget {
  const PracticeGuide({
    super.key,
    required this.language,
    required this.initialTopic,
  });
  final String language;
  final GuideTopic initialTopic;

  @override
  State<PracticeGuide> createState() => _PracticeGuideState();
}

class _PracticeGuideState extends State<PracticeGuide> {
  late GuideTopic topic = widget.initialTopic;
  String t(String de, String en) => widget.language == 'de' ? de : en;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = switch (topic) {
      GuideTopic.breathing => [
        (
          t('Sicher ankommen', 'Get comfortable'),
          t(
            'Setz oder leg dich an einen trockenen, sicheren Ort. Lass deinem Bauch Platz. Übe nie im Stehen, beim Fahren oder in der Nähe von Wasser.',
            'Sit or lie down somewhere safe and dry. Give your belly room to move. Never practise standing up, driving or near water.',
          ),
        ),
        (
          t('30 tiefe Atemzüge', '30 deep breaths'),
          t(
            'Atme durch Nase oder Mund tief ein und lass den Bauch mitgehen. Lass die Luft locker durch den Mund entweichen. Atme ohne Pause weiter, in deinem Rhythmus.',
            'Breathe in deeply through your nose or mouth. Let your belly expand. Release through your mouth without pushing. Continue at a comfortable rhythm.',
          ),
        ),
        (
          t('Nach dem Ausatmen innehalten', 'Pause after exhaling'),
          t(
            'Lass nach dem letzten Ausatmen die Luft draußen. Atme beim ersten Atemimpuls wieder ein und tippe dabei auf die Atemtaste. Du musst keine Zeit erreichen.',
            'Pause after your last exhale. Breathe in as soon as you feel the urge and tap the breathing button as you do. There is no time to beat.',
          ),
        ),
        (
          t('Erholungsatem', 'Recovery breath'),
          t(
            'Atme tief ein, halte bis zu 15 Sekunden, solange es angenehm ist, und lass los. Du kannst jederzeit früher ausatmen. Üblich sind drei bis vier Runden.',
            'Take a deep breath, hold for up to 15 seconds if comfortable, then release. You can exhale earlier at any time. Three or four rounds are typical.',
          ),
        ),
        (
          t('Nachspüren', 'Settle afterwards'),
          t(
            'Atme ganz normal weiter und bleib noch einige Minuten sitzen oder liegen. Steh erst auf, wenn du dich wieder völlig sicher fühlst. Halte die Kälteübung zeitlich getrennt.',
            'Return to normal breathing and stay seated or lying down for a few minutes. Wait until you feel fully steady before standing. Keep cold exposure separate.',
          ),
        ),
      ],
      GuideTopic.cold => [
        (
          t('Mit der Dusche beginnen', 'Start with a shower'),
          t(
            'Dusche zunächst warm und stelle zum Schluss kurz auf kühl. 30 Sekunden sind eine mögliche Orientierung. Du kannst jederzeit früher aufhören.',
            'Take a warm shower and finish with a brief cool rinse. Thirty seconds is an optional starting point. Stop earlier whenever you want.',
          ),
        ),
        (
          t('Ruhig weiteratmen', 'Breathe normally'),
          t(
            'Im und am Wasser keine Atemübungen und kein Luftanhalten. Übe Atmung und Kälte zeitlich getrennt. Geh erst ans Wasser, wenn du wieder ganz sicher und klar bist.',
            'Never do breathwork or hold your breath in or near water. Keep the two practices separate. Only approach water when you feel fully steady and alert.',
          ),
        ),
        (
          t('Behutsam steigern', 'Build up gradually'),
          t(
            'Wiederhole nur, was dir bekommt. Du entscheidest, ob du die Dauer überhaupt verlängerst. Ein Eisbad ist optional und nur mit einer Begleitperson und sicherem Ausstieg sinnvoll.',
            'Repeat only what feels right. You decide whether to extend your time. Ice baths are optional. Never take one alone or without a safe way out.',
          ),
        ),
        (
          t('Frühzeitig aufhören', 'Stop early'),
          t(
            'Bei Unwohlsein, Schwindel oder unkontrollierter Atmung sofort raus aus der Kälte. Trockne dich ab und wärme dich auf. Puls und Timer sagen dir nicht, ob es sicher ist, weiterzumachen.',
            'Leave the cold immediately if you feel unwell, dizzy or unable to control your breathing. Dry off and warm up. Heart rate and timers cannot tell you if it is safe to continue.',
          ),
        ),
      ],
      GuideTopic.focus => [
        (
          t('Einen Vorsatz wählen', 'Choose an intention'),
          t(
            'Was möchtest du heute üben? Nimm dir eine Minute und wähle eine konkrete Handlung, zum Beispiel die Schultern bewusst locker zu lassen.',
            'What would you like to practise today? Take a minute to choose one specific action, such as letting your shoulders soften.',
          ),
        ),
        (
          t('Aufmerksam bleiben', 'Stay present'),
          t(
            'Spüre, wie sich dein Körper gerade anfühlt. Wenn deine Gedanken abschweifen, kehre zum natürlichen Atem zurück. Erzwinge nichts.',
            'Notice how your body feels right now. If your mind wanders, return to your natural breathing. Never force it.',
          ),
        ),
        (
          t('Einen Platz im Alltag finden', 'Make room for practice'),
          t(
            'Verbinde die Übung mit einem vertrauten Moment, etwa nach dem Aufwachen. Auch ein Ruhetag darf zu deiner Routine gehören.',
            'Pair your practice with a familiar moment, such as waking up. Rest days can be part of your routine too.',
          ),
        ),
      ],
    };
    return Scaffold(
      appBar: NordicAppBar(
        title: Text(
          t('Die Methode', 'The method'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: nordicPageWidth),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
              children: [
                Text(
                  t('Drei Säulen', 'Three pillars'),
                  style: theme.textTheme.headlineLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  t(
                    'Die Wim-Hof-Methode verbindet Atmung, Kälte und mentale Ausrichtung.',
                    'The Wim Hof Method combines breathing, cold exposure and commitment.',
                  ),
                ),
                const SizedBox(height: 16),
                NordicSegmented<GuideTopic>(
                  segments: [
                    ButtonSegment(
                      value: GuideTopic.breathing,
                      label: Text(t('Atmen', 'Breathe')),
                    ),
                    ButtonSegment(
                      value: GuideTopic.cold,
                      label: Text(t('Kälte', 'Cold')),
                    ),
                    ButtonSegment(
                      value: GuideTopic.focus,
                      label: Text(t('Fokus', 'Focus')),
                    ),
                  ],
                  selected: {topic},
                  onSelectionChanged: (v) => setState(() => topic = v.first),
                ),
                const SizedBox(height: 8),
                NordicCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0) const SizedBox(height: 18),
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 15,
                              backgroundColor:
                                  theme.colorScheme.primaryContainer,
                              child: Text(
                                '${i + 1}',
                                style: theme.textTheme.labelLarge!.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                items[i].$1,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(items[i].$2),
                      ],
                    ],
                  ),
                ),
                NordicCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const NordicSymbol(
                            Icons.shield_outlined,
                            size: 38,
                            warm: true,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              t('Vor dem Training', 'Before practice'),
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        t(
                          'Übe nicht in der Schwangerschaft, bei Epilepsie, Herzkrankheiten, Bluthochdruck, Nierenversagen, Kälteurtikaria, sekundärem Raynaud-Syndrom, nach einem Schlaganfall oder einer kürzlichen Operation. Bei Erkrankungen oder Unsicherheit frag vorher ärztlich nach.',
                          'Avoid the method during pregnancy, with epilepsy, heart disease, high blood pressure, kidney failure, cold urticaria or secondary Raynaud’s, or after a stroke or recent surgery. Seek medical advice first if you have a health condition or are unsure.',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        t(
                          'Eine Ohnmacht ist möglich. Brich bei Beschwerden ab. Nach einer Ohnmacht lass dich vor dem nächsten Training ärztlich untersuchen.',
                          'Fainting is possible. Stop if you feel unwell. If you faint, get medical advice before practising again.',
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        t(
                          'Easy Hof ist eine unabhängige Begleit-App. Die Fokusminute ist eine eigene Übung von Easy Hof.',
                          'Easy Hof is an independent companion app. The focus minute is an Easy Hof exercise.',
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SunButton(
                  icon: Icons.arrow_forward_rounded,
                  label: switch (topic) {
                    GuideTopic.breathing => t(
                      'Atemübung einrichten',
                      'Set up breathing',
                    ),
                    GuideTopic.cold => t(
                      'Kältetraining einrichten',
                      'Set up cold exposure',
                    ),
                    GuideTopic.focus => t('Fokus wählen', 'Choose a focus'),
                  },
                  onPressed: () => Navigator.pop(context, topic),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
