import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'breathing.dart';
import 'breathing_setup.dart';
import 'breathing_view.dart';
import 'cold_training.dart';
import 'daily_focus.dart';
import 'fjord_scene.dart';
import 'hof_glyph.dart';
import 'practice_guide.dart';
import 'session_summary.dart';
import 'today.dart';
import 'platform.dart';
import 'nordic.dart';
import 'privacy_policy.dart';
import 'manual_cold.dart';
import 'training_history.dart';
import 'training_safety.dart';
import 'wear_companion.dart';

const isWear = bool.fromEnvironment('WEAR');
void main() => runApp(const EasyHof());

enum _Page { today, breathing, cold, history, settings }

class EasyHof extends StatefulWidget {
  const EasyHof({super.key, this.elapsedMs});
  final int Function()? elapsedMs;
  @override
  State<EasyHof> createState() => _EasyHofState();
}

class _EasyHofState extends State<EasyHof> with WidgetsBindingObserver {
  late BuildContext dialogContext;
  String language =
      WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'de'
      ? 'de'
      : 'en';
  bool voice = true;
  RhythmAudio rhythmAudio = RhythmAudio.sounds;
  bool haptics = true;
  int rounds = 3, breaths = 30, pace = 6;
  _Page page = _Page.today;
  _Page settingsOrigin = _Page.today;
  ThemeMode appearance = ThemeMode.system;
  late final lightTheme = nordicTheme(Brightness.light, wear: isWear);
  late final darkTheme = nordicTheme(Brightness.dark, wear: isWear);
  Intention? intention;
  String? focusDay;
  int reminder = -1;
  int goal = 30;
  String coldType = 'shower';
  double? temperature;
  bool busy = false, loaded = false;
  String? error;
  Map<String, dynamic> data = {};
  BreathingSession? breathing;
  Timer? timer;
  final Stopwatch clock = Stopwatch();
  int get elapsed => widget.elapsedMs?.call() ?? clock.elapsedMilliseconds;
  int lastTick = 0;
  bool completing = false;
  String? lastCue;
  String? breathingId;
  int pulseTicks = 0;
  final landscape = ValueNotifier<double>(0);
  Map<String, dynamic>? pendingBreathing;
  final started = <String, String>{};
  String t(String de, String en) => language == 'de' ? de : en;
  Map<String, dynamic>? get cold => data['active'] is Map
      ? Map<String, dynamic>.from(data['active'] as Map)
      : null;
  List<Map<String, dynamic>> history = const [];
  int snapshotNumber = 0, appliedSnapshot = 0;
  String? coldFailureId;
  String? stopRequestedId;
  PracticeToday todaySummary = const PracticeToday();
  String? previousLiveData;
  String currentDay = localDay(DateTime.now());
  bool foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    init();
    clock.start();
    timer = Timer.periodic(const Duration(milliseconds: 200), (_) => tick());
  }

  Future<void> init() async {
    try {
      final raw = await Device.call<String>('settings');
      if (raw != null && raw.isNotEmpty) {
        final s = jsonDecode(raw) as Map;
        language = s['language'] == 'en' ? 'en' : 'de';
        voice = s['voice'] != false;
        rhythmAudio =
            RhythmAudio.values
                .where((mode) => mode.name == s['rhythmAudio'])
                .firstOrNull ??
            RhythmAudio.sounds;
        haptics = s['haptics'] != false;
        rounds = (s['rounds'] as num? ?? 3).toInt().clamp(1, 10);
        breaths = (s['breaths'] as num? ?? 30).toInt().clamp(10, 60);
        pace = switch (s['pace']) {
          4 => 4,
          8 => 8,
          _ => 6,
        };
        appearance =
            ThemeMode.values
                .where((v) => v.name == s['appearance'])
                .firstOrNull ??
            ThemeMode.system;
        if (s['focusDay'] == localDay(DateTime.now())) {
          focusDay = s['focusDay'] as String;
          intention = Intention.values
              .where((v) => v.name == s['intention'])
              .firstOrNull;
        }
      }
      await refresh();
      if (!isWear) {
        if (cold != null) page = _Page.cold;
        await refreshReminder();
      }
    } catch (_) {
      error = t('Daten konnten nicht geladen werden.', 'Could not load data.');
    }
    if (mounted) setState(() => loaded = true);
  }

  Future<void> settings() async {
    try {
      await Device.call('settings', {
        'json': jsonEncode({
          'language': language,
          'voice': voice,
          'rhythmAudio': rhythmAudio.name,
          'haptics': haptics,
          'rounds': rounds,
          'breaths': breaths,
          'pace': pace,
          'appearance': appearance.name,
          if (focusDay == localDay(DateTime.now()) && intention != null) ...{
            'focusDay': focusDay,
            'intention': intention!.name,
          },
        }),
      });
    } catch (_) {
      showError(
        t(
          'Einstellungen konnten nicht gespeichert werden.',
          'Could not save settings.',
        ),
      );
    }
  }

  Future<void> refreshReminder() async {
    try {
      final value = await Device.call<int>('getReminder') ?? -1;
      if (mounted && value != reminder) setState(() => reminder = value);
    } on PlatformException {
      // Training stays available when local notifications are unavailable.
    }
  }

  Future<void> refresh() async {
    final request = ++snapshotNumber;
    final next = await Device.snapshot(revision: data['revision'] as int?);
    if (!mounted || request < appliedSnapshot) return;
    appliedSnapshot = request;
    final archive = next.remove('sessions') as List?;
    final today = localDay(DateTime.now());
    final live = jsonEncode(next);
    if (archive == null &&
        !isWear &&
        live == previousLiveData &&
        today == currentDay) {
      return;
    }
    final incomingCold = next['active'] is Map;
    final wasCold = data['active'] is Map;
    final interrupted =
        incomingCold && breathing != null && !breathing!.paused && !completing;
    setState(() {
      previousLiveData = live;
      data = next;
      if (stopRequestedId != null && cold?['id'] != stopRequestedId) {
        if (error == awaitingStop) error = null;
        stopRequestedId = null;
      }
      final failure = next['coldError'];
      if (failure is Map &&
          failure['id'] is String &&
          failure['id'] != coldFailureId) {
        coldFailureId = failure['id'] as String;
        error = coldProblem('coldStorage');
      }
      if (archive != null) {
        history = archive
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (!isWear && (archive != null || today != currentDay)) {
        todaySummary = PracticeToday.from(history, DateTime.now());
      }
      currentDay = today;
      if (isWear && next['companionSettings'] is Map) {
        final value = next['companionSettings']['language'];
        if (value == 'de' || value == 'en') language = value as String;
      }
      if (!isWear && wasCold && !incomingCold) temperature = null;
      if (interrupted) {
        breathing!.paused = true;
      }
    });
    if (interrupted) {
      Device.call('stopSpeech');
      sendBreathingPulse();
    }
  }

  int refreshTicks = 0;
  bool refreshing = false;
  void tick() {
    if (!foreground && !isWear) return;
    final now = elapsed;
    final delta = now - lastTick;
    lastTick = now;
    final b = breathing;
    if (b != null && !b.paused && b.phase != BreathPhase.done) {
      // A stalled UI must never silently skip breathing instructions.
      if (delta > 1500) {
        b.paused = true;
        Device.call('stopSpeech');
      } else {
        b.advance(delta);
        cue();
      }
      if (mounted) setState(() {});
      if (b.phase == BreathPhase.done && !completing) finishBreathing();
    }
    if (b != null) {
      final limit = b.phaseLimit ?? 1;
      final progress = (b.phaseMs / limit).clamp(0.0, 1.0);
      landscape.value = switch (b.phase) {
        BreathPhase.inhale => progress,
        BreathPhase.exhale => 1 - progress,
        BreathPhase.recovery => (b.phaseMs / 1200).clamp(0.0, 1.0),
        BreathPhase.rest => 1 - progress,
        _ => 0,
      };
      if (!completing && ++pulseTicks % 5 == 0) sendBreathingPulse();
    } else {
      landscape.value = 0;
    }
    if (++refreshTicks % 5 == 0 && !refreshing) {
      refreshing = true;
      refresh()
          .catchError((Object _) {})
          .whenComplete(() => refreshing = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (state != AppLifecycleState.resumed && breathing != null) {
      breathing!.paused = true;
      sendBreathingPulse();
      Device.call('stopSpeech');
      if (mounted) setState(() {});
    }
    if (state == AppLifecycleState.resumed) {
      if (resumed != null && !resumed!.isCompleted) resumed!.complete();
      lastTick = elapsed;
      refresh().catchError((Object _) {});
      if (!isWear && !busy) refreshReminder();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    clock.stop();
    WidgetsBinding.instance.removeObserver(this);
    landscape.dispose();
    super.dispose();
  }

  void showError(String message) {
    if (mounted) setState(() => error = message);
  }

  String? coldProblem(String code) => switch (code) {
    'coldStorage' => t(
      'Kältetraining konnte nicht vollständig gespeichert werden. Prüfe den Verlauf und den freien Speicher.',
      'Could not save the whole cold session. Check history and available storage.',
    ),
    'active' => t(
      'Es läuft bereits ein Training.',
      'A session is already running.',
    ),
    'coldStart' => t(
      'Der Kältetimer konnte nicht starten. Versuche es erneut.',
      'The cold timer could not start. Please try again.',
    ),
    'coldChanged' => t(
      'Die laufende Einheit hat gewechselt. Bitte prüfe den Timer.',
      'The active session has changed. Check the timer.',
    ),
    _ => null,
  };

  Future<void> action(Future<void> Function() fn) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await fn();
    } on PlatformException catch (e) {
      final problem = coldProblem(e.code);
      if (problem != null) {
        await refresh().catchError((Object _) {});
      }
      showError(
        problem ?? e.message ?? t('Aktion fehlgeschlagen.', 'Action failed.'),
      );
    } catch (_) {
      showError(
        t(
          'Aktion fehlgeschlagen. Bitte erneut versuchen.',
          'Action failed. Please try again.',
        ),
      );
    }
    if (mounted) setState(() => busy = false);
  }

  Future<bool> confirm(String title, String message, {String? accept}) async =>
      await showDialog<bool>(
        context: dialogContext,
        builder: (context) => isWear
            ? WearConfirmation(
                title: title,
                message: message,
                back: t('Zurück', 'Back'),
                accept: accept ?? t('Verstanden', 'Understood'),
              )
            : AlertDialog(
                title: Text(title),
                content: SingleChildScrollView(child: Text(message)),
                actions: [
                  NordicButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(t('Zurück', 'Back')),
                  ),
                  NordicButton(
                    tone: NordicTone.sun,
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(accept ?? t('Verstanden', 'Understood')),
                  ),
                ],
              ),
      ) ??
      false;

  Future<void> startBreathing() async {
    if (cold != null) {
      showError(
        t('Beende zuerst das Kältetraining.', 'Finish cold training first.'),
      );
      return;
    }
    if (await safetyPrompt(cold: false) == null || !mounted || !foreground) {
      return;
    }

    // A watch can start recording while the safety dialog is open.
    await refresh();
    if (!mounted || cold != null) {
      showError(
        t('Beende zuerst das Kältetraining.', 'Finish cold training first.'),
      );
      return;
    }

    breathingId =
        'breath-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(0x100000000)}';
    final b = BreathingSession(
      rounds: rounds,
      breaths: breaths,
      cycleSeconds: pace,
    )..start();
    started['breathing'] = DateTime.now().toUtc().toIso8601String();
    lastTick = elapsed;
    lastCue = null;
    completing = false;
    await Device.call('keepScreen', {'enabled': true});
    if (!mounted || !foreground || cold != null) {
      await Device.call('keepScreen', {'enabled': false});
      return;
    }
    lastTick = elapsed;
    setState(() => breathing = b);
    sendBreathingPulse();
    cue();
  }

  // Capture a tap between two periodic updates in the phase it belongs to.
  void changePhase(void Function(BreathingSession) change) {
    final b = breathing;
    if (b == null || b.paused || completing) return;
    final now = elapsed;
    final delta = now - lastTick;
    lastTick = now;
    if (delta > 1500) {
      b.paused = true;
      Device.call('stopSpeech');
      sendBreathingPulse();
    } else {
      b.advance(delta);
      change(b);
      cue();
    }
    setState(() {});
  }

  void cue() {
    final b = breathing;
    if (b == null || b.paused) return;
    final key = '${b.phase}-${b.round}-${b.breath}';
    if (lastCue == key) return;
    lastCue = key;
    final rhythm =
        b.phase == BreathPhase.inhale ||
        (b.phase == BreathPhase.exhale && !b.isFinalExhale);
    if (voice &&
        b.phase != BreathPhase.ready &&
        (!rhythm || rhythmAudio != RhythmAudio.phases)) {
      Device.playCue(
        b.isFinalExhale ? 'final_exhale' : b.phase.name,
        language,
        spoken: rhythm && rhythmAudio == RhythmAudio.spoken,
        seconds:
            (b.phase == BreathPhase.inhale || b.phase == BreathPhase.exhale)
            ? pace ~/ 2
            : null,
      ).catchError((Object _) {
        if (mounted) {
          setState(() {
            voice = false;
            error = t(
              'Audio konnte nicht abgespielt werden. Die Übung läuft ohne Sprache weiter.',
              'Audio could not be played. The session continues without speech.',
            );
          });
        }
      });
    }
    if (haptics &&
        (b.phase == BreathPhase.retention || b.phase == BreathPhase.done)) {
      HapticFeedback.mediumImpact();
    }
  }

  Future<void> finishBreathing({bool interrupted = false}) async {
    if (completing) return;
    setState(() {
      completing = true;
      error = null;
    });
    final b = breathing!;
    try {
      await Device.call('keepScreen', {'enabled': false});
      if (interrupted) await Device.call('stopSpeech');
    } on PlatformException {
      // Releasing optional device controls cannot prevent a local save.
    }
    pendingBreathing = {
      'id': breathingId,
      'kind': 'breathing',
      'startedAt': started['breathing'],
      'durationMs': b.totalMs,
      'endedAt': DateTime.now().toUtc().toIso8601String(),
      'retentions': b.retentions,
      'rounds': b.rounds,
      'breaths': b.breaths,
      'cycleSeconds': b.cycleSeconds,
      'interrupted': interrupted,
    };
    await sendBreathingPulse(ended: true);
    await saveBreathing();
  }

  Future<void> sendBreathingPulse({bool ended = false}) async {
    final b = breathing;
    if (isWear || b == null || breathingId == null) return;
    try {
      await Device.call('breathingPulse', {
        'json': jsonEncode({
          'id': breathingId,
          'startedAt': started['breathing'],
          'kind': 'breathing',
          'elapsedMs': b.totalMs,
          'paused': b.paused,
          'ended': ended || completing,
          'language': language,
          'sentAt': DateTime.now().millisecondsSinceEpoch,
        }),
      });
    } catch (_) {
      /* Optional pulse never blocks the breathing exercise. */
    }
  }

  bool saving = false;

  Future<void> saveBreathing() async {
    final record = pendingBreathing;
    if (record == null || saving) return;
    saving = true;
    try {
      await Device.save(record);
    } catch (_) {
      if (mounted) {
        setState(() {
          breathing!.paused = true;
          error = t(
            'Speichern fehlgeschlagen. Bitte erneut speichern.',
            'Save failed. Please retry.',
          );
        });
      }
      return;
    } finally {
      saving = false;
    }
    if (!mounted) return;
    setState(() {
      pendingBreathing = null;
      breathing = null;
      completing = false;
      page = _Page.today;
      error = null;
    });
    try {
      await refresh();
    } catch (_) {
      showError(
        t(
          'Gespeichert. Der Verlauf wird später aktualisiert.',
          'Saved. History will refresh later.',
        ),
      );
    }
    if (mounted && cold == null) await showSummary(record);
  }

  Future<void> showSummary(Map<String, dynamic> session) async {
    final showHistory = await showModalBottomSheet<bool>(
      context: dialogContext,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: nordicPageWidth),
      builder: (_) => SessionSummary(session: session, language: language),
    );
    if (mounted && showHistory == true) selectPage(_Page.history);
  }

  Future<void> addManualCold() async {
    if (isWear) return;
    final saved = await Navigator.of(dialogContext).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            ManualColdSession(language: language, initialKind: coldType),
      ),
    );
    if (saved == true && mounted) {
      await refresh();
      if (mounted) setState(() => page = _Page.history);
    }
  }

  Widget manualColdButton() => NordicButton.icon(
    onPressed: busy ? null : () => action(addManualCold),
    icon: const Icon(Icons.add_rounded),
    label: Text(t('Manuell nachtragen', 'Add manually')),
  );

  Future<int?> safetyPrompt({required bool cold}) => showDialog<int>(
    context: dialogContext,
    builder: (_) => TrainingSafety(language: language, cold: cold),
  );

  Completer<void>? resumed;

  // Android may return the permission result just before Activity.onResume.
  Future<bool> backFromPermission() async {
    if (!foreground && mounted) {
      final pending = resumed = Completer<void>();
      await pending.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () {},
      );
      resumed = null;
    }
    return mounted && foreground;
  }

  bool get coldStartBlocked {
    if (cold != null || breathing != null || data['watchPulse'] is Map) {
      return true;
    }
    final request = data['breathingRequest'];
    if (!isWear || request is! Map || request['ended'] == true) return false;
    final sent = request['sentAt'];
    if (sent is! num) return false;
    final age = DateTime.now().millisecondsSinceEpoch - sent;
    return age >= 0 && age <= 30000;
  }

  Future<void> startCold() async {
    final delay = isWear ? 0 : await safetyPrompt(cold: true);
    if (delay == null || !mounted || !foreground || coldStartBlocked) return;
    final hr = isWear && await Device.call<bool>('requestHeartRate') == true;
    if (!await backFromPermission()) return;
    await Device.call<bool>('requestNotifications');
    if (!await backFromPermission() || !mounted) return;
    if (delay > 0) {
      final ready = await showDialog<bool>(
        context: dialogContext,
        barrierDismissible: false,
        builder: (_) =>
            ColdLeadIn(language: language, seconds: delay, haptics: haptics),
      );
      if (ready != true) return;
    }
    await refresh();
    if (!mounted || !foreground || coldStartBlocked) return;

    await Device.call('startCold', {
      'kind': coldType,
      'temperature': temperature,
      'goalSeconds': goal,
      'heartRate': hr,
      'language': language,
    });
    await refresh();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Easy Hof',
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: {
        ...WidgetsBinding.instance.platformDispatcher.locales.where(
          GlobalMaterialLocalizations.delegate.isSupported,
        ),
        const Locale('de'),
        const Locale('en'),
      }.toList(),
      builder: (context, child) => NordicBackdrop(
        breath: landscape,
        oled: isWear,
        plain: !isWear && page == _Page.today && breathing == null,
        child: child!,
      ),
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: isWear ? ThemeMode.dark : appearance,
      home: Builder(
        builder: (innerContext) {
          // Dialogs need a context below MaterialApp.
          // Keep the calendar and labels in the selected app language, while
          // native-style date/time picker routes retain the device locale.
          return Localizations.override(
            context: innerContext,
            locale: Locale(language),
            child: _HomeScope(owner: this),
          );
        },
      ),
    );
  }

  Widget content(BuildContext context) {
    if (!loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (breathing != null) return breathingView(context);
    if (isWear) {
      return WearCompanion(
        data: data,
        language: language,
        busy: busy,
        error: error,
        onStartCold: (kind, seconds, temp) => action(() async {
          coldType = kind;
          goal = seconds;
          temperature = temp;
          await startCold();
        }),
        onStopCold: () => action(() async {
          await Device.call('stopCold', {'id': cold?['id']});
          await refresh();
        }),
        onStartPulse: () => action(() async {
          final allowed = await Device.call<bool>('requestHeartRate') ?? false;
          if (allowed) {
            if (!await backFromPermission()) return;
            await Device.call<bool>('requestNotifications');
            if (!await backFromPermission()) return;
            await refresh();
            if (!mounted ||
                !foreground ||
                cold != null ||
                data['watchPulse'] is Map) {
              return;
            }
            await Device.call('startBreathingPulse');
          } else {
            showError(
              t(
                'Pulszugriff nicht freigegeben.',
                'Heart-rate access was not granted.',
              ),
            );
          }
          await refresh();
        }),
        onStopPulse: () => action(() async {
          await Device.call('stopBreathingPulse');
          await refresh();
        }),
      );
    }
    final now = DateTime.now();
    final active = cold;
    final canStart = !busy && active == null;
    final startButton = switch (page) {
      _Page.breathing when active == null => SunButton(
        onPressed: canStart ? () => action(startBreathing) : null,
        label: t('Atmen starten', 'Start breathing'),
      ),
      _Page.cold when active == null => SunButton(
        onPressed: canStart ? () => action(startCold) : null,
        label: t('Starten', 'Start'),
      ),
      _ => null,
    };
    // Keep the main action within reach while adjusting a long form. In
    // short windows put it inside the list so controls still fit above it.
    final pinStart = MediaQuery.sizeOf(context).height >= 510 && error == null;
    final title = switch (page) {
      _Page.today => '',
      _Page.breathing => t('Atemübung', 'Breathing'),
      _Page.cold => t('Kältetraining', 'Cold exposure'),
      _Page.history => t('Verlauf', 'History'),
      _Page.settings => t('Einstellungen', 'Settings'),
    };
    final body = switch (page) {
      _Page.today => [
        TodayView(
          language: language,
          now: now,
          summary: todaySummary,
          rounds: rounds,
          breaths: breaths,
          voice: voice,
          coldActive: active != null,
          focus: focusDay == localDay(now) ? intention?.title(language) : null,
          onBreathe: canStart ? () => action(startBreathing) : null,
          onEdit: () => selectPage(_Page.breathing),
          onCold: () => selectPage(_Page.cold),
          onFocus: canStart ? openFocus : null,
          onGuide: openGuide,
        ),
      ],
      _Page.breathing => [
        BreathingSetup(
          language: language,
          rounds: rounds,
          breaths: breaths,
          pace: pace,
          guidance: guidanceControl(),
          coldActive: active != null,
          onRhythm: (r, b, p) {
            setState(() {
              rounds = r;
              breaths = b;
              pace = p;
            });
            settings();
          },
          onGuide: () => openGuide(GuideTopic.breathing),
        ),
      ],
      _Page.cold => [
        if (active != null)
          ColdTimer(
            active: active,
            language: language,
            heartStatus: hrStatus(active['hrStatus'].toString()),
            onStop: busy ? null : () => action(stopCold),
          )
        else
          ColdSetup(
            language: language,
            kind: coldType,
            goal: goal,
            temperature: temperature,
            onKind: (kind) {
              if (kind == coldType) return;
              setState(() {
                coldType = kind;
                goal = kind == 'shower' ? 30 : 0;
                temperature = null;
              });
            },
            onGoal: (v) => setState(() => goal = v),
            onTemperature: (v) => setState(() => temperature = v),
            manualButton: manualColdButton(),
            onGuide: () => openGuide(GuideTopic.cold),
          ),
      ],
      _Page.history => historyView(),
      _Page.settings => settingsView(),
    };
    final theme = Theme.of(context);
    return PopScope(
      canPop: page == _Page.today,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          selectPage(page == _Page.settings ? settingsOrigin : _Page.today);
        }
      },
      child: Scaffold(
        appBar:
            page == _Page.cold &&
                active != null &&
                MediaQuery.sizeOf(context).height < 460
            ? null
            : NordicAppBar(
                automaticallyImplyLeading: false,
                title: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (page == _Page.settings)
                      NordicIconButton(
                        tooltip: t('Zurück', 'Back'),
                        onPressed: () => selectPage(settingsOrigin),
                        icon: const Icon(Icons.arrow_back_rounded),
                      )
                    else
                      const EasyHofMark(),
                    const SizedBox(width: 8),
                    const Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Easy Hof'),
                      ),
                    ),
                  ],
                ),
                actions: [
                  if (page != _Page.settings) ...[
                    NordicIconButton(
                      tooltip: t('Anleitung', 'Guide'),
                      onPressed: () => openGuide(
                        page == _Page.cold
                            ? GuideTopic.cold
                            : GuideTopic.breathing,
                      ),
                      icon: const HofGlyph(Icons.menu_book_outlined),
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (page != _Page.settings)
                    NordicIconButton(
                      tooltip: t('Einstellungen', 'Settings'),
                      onPressed: () => selectPage(_Page.settings),
                      icon: const Icon(Icons.tune_rounded),
                    ),
                ],
              ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: nordicPageWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (active != null && page != _Page.cold)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                      child: NordicButton.icon(
                        tone: NordicTone.sun,
                        onPressed: () => selectPage(_Page.cold),
                        icon: const Icon(Icons.timer_rounded),
                        height: 48,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${t("Zum Kältetimer", "Return to timer")} · ${durationLabel((active["durationMs"] as num? ?? 0).toInt())}',
                          ),
                        ),
                      ),
                    ),
                  if (error != null)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * .21,
                      ),
                      child: Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 6,
                        ),
                        color: theme.colorScheme.errorContainer,
                        child: SingleChildScrollView(
                          primary: false,
                          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    error!,
                                    style: TextStyle(
                                      color: theme.colorScheme.onErrorContainer,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              NordicIconButton(
                                tooltip: t('Schließen', 'Dismiss'),
                                onPressed: () => setState(() => error = null),
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (page == _Page.today)
                    Expanded(child: body.single)
                  else if (page == _Page.cold && active != null)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: body.single,
                      ),
                    )
                  else
                    Expanded(
                      child: ListView(
                        key: ValueKey((
                          page,
                          active != null && page == _Page.cold,
                        )),
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                        children: [
                          if (title.isNotEmpty) ...[
                            Semantics(
                              header: true,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    title,
                                    style: theme.textTheme.headlineLarge,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          ...body,
                          if (startButton != null && !pinStart)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: startButton,
                            ),
                        ],
                      ),
                    ),
                  if (startButton != null && pinStart)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            theme.colorScheme.surface,
                            theme.colorScheme.surface.withValues(alpha: .5),
                            theme.colorScheme.surface.withValues(alpha: 0),
                          ],
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                        child: startButton,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),

        bottomNavigationBar: page == _Page.settings
            ? null
            : NordicNavigationBar(
                selectedIndex: page.index,
                onDestinationSelected: (i) => selectPage(_Page.values[i]),
                destinations: [
                  NavigationDestination(
                    icon: const HofGlyph(Icons.wb_twilight_rounded),
                    label: t('Heute', 'Today'),
                  ),
                  NavigationDestination(
                    icon: const HofGlyph(Icons.air_rounded),
                    label: t('Atmen', 'Breathe'),
                  ),
                  NavigationDestination(
                    icon: const HofGlyph(Icons.ac_unit_rounded),
                    label: t('Kälte', 'Cold'),
                  ),
                  NavigationDestination(
                    icon: const HofGlyph(Icons.insights_rounded),
                    label: t('Verlauf', 'History'),
                  ),
                ],
              ),
      ),
    );
  }

  void selectPage(_Page next) {
    if (page == next) return;
    setState(() {
      if (next == _Page.settings) settingsOrigin = page;
      page = next;
    });
  }

  Future<void> openGuide([GuideTopic topic = GuideTopic.breathing]) async {
    final initial = cold == null ? topic : GuideTopic.cold;
    final result = await Navigator.of(dialogContext).push<GuideTopic>(
      MaterialPageRoute(
        builder: (_) =>
            PracticeGuide(language: language, initialTopic: initial),
      ),
    );
    if (!mounted) return;
    switch (result) {
      case GuideTopic.breathing:
        selectPage(_Page.breathing);
      case GuideTopic.cold:
        selectPage(_Page.cold);
      case GuideTopic.focus:
        await openFocus();
      case null:
        return;
    }
  }

  Future<void> openFocus() async {
    if (cold != null) {
      selectPage(_Page.cold);
      return;
    }
    final result = await Navigator.of(dialogContext).push<Intention>(
      MaterialPageRoute(
        builder: (_) => DailyFocus(
          language: language,
          haptics: haptics,
          initial: focusDay == localDay(DateTime.now()) ? intention : null,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      intention = result;
      focusDay = localDay(DateTime.now());
      page = _Page.today;
    });
    await settings();
  }

  String get awaitingStop => t(
    'Stopp angefordert. Prüfe, ob die Uhr die Einheit beendet hat.',
    'Stop requested. Check that the session has ended on your watch.',
  );

  Future<void> stopCold() async {
    final id = cold?['id'];
    await Device.call('stopCold', {'id': id});
    await refresh();
    if (!mounted || (id != null && coldFailureId == id)) return;
    if (cold != null) {
      if (cold?['id'] != id) {
        showError(coldProblem('coldChanged')!);
        return;
      }
      stopRequestedId = id as String?;
      showError(awaitingStop);
      return;
    }
    final saved = history.where((s) => s['id'] == id && id != null).firstOrNull;
    setState(() {
      temperature = null;
      page = saved == null ? _Page.history : _Page.today;
    });
    if (saved != null) await showSummary(saved);
  }

  Widget panel(List<Widget> children) => NordicCard(
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

  Widget space() => const SizedBox(height: 16);

  String hrStatus(String status) => switch (status) {
    'watch' => t('Uhr für Pulsmessung öffnen', 'Open watch for heart rate'),
    'busy' => t('Ein anderes Training ist aktiv', 'Another workout is active'),
    'denied' => t('Pulszugriff nicht erlaubt', 'Heart rate access not granted'),
    'unavailable' => t('Kein Pulssensor verfügbar', 'No heart rate sensor'),
    'waiting' => t('Warte auf Sensor …', 'Waiting for sensor …'),
    'unreliable' => t('Kein zuverlässiges Signal', 'No reliable signal'),
    'stale' => t('Warte auf aktuellen Messwert', 'Waiting for fresh reading'),
    _ => '',
  };

  List<Widget> historyView() => [
    TrainingHistory(
      sessions: history,
      language: language,
      manualButton: isWear ? null : manualColdButton(),
      onDelete: (session) async {
        if (!await confirm(
          t('Einheit löschen?', 'Delete session?'),
          t(
            'Wird beim nächsten Sync auch auf dem anderen Gerät gelöscht.',
            'Will also be deleted on your other device after syncing.',
          ),
          accept: t('Löschen', 'Delete'),
        )) {
          return false;
        }
        await Device.call('deleteSession', {'id': session['id']});
        await refresh();
        return true;
      },
    ),
  ];

  String dateLabel(String? iso) {
    final d = DateTime.tryParse(iso ?? '')?.toLocal();
    if (d == null) return '';
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year} · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  Future<void> setReminder({required bool enabled}) async {
    int minutes = -1;
    if (enabled) {
      final picked = await showTimePicker(
        context: dialogContext,
        initialTime: reminder < 0
            ? const TimeOfDay(hour: 8, minute: 0)
            : TimeOfDay(hour: reminder ~/ 60, minute: reminder % 60),
      );
      if (picked == null || !mounted) return;
      minutes = picked.hour * 60 + picked.minute;
      final allowed = await Device.call<bool>('requestNotifications') ?? false;
      if (!allowed) {
        showError(
          t(
            'Für die Erinnerung sind Benachrichtigungen erforderlich. Du kannst sie in Android erlauben.',
            'Reminders need notifications. You can allow them in Android settings.',
          ),
        );
        return;
      }
    }
    final success = await Device.call<bool>('setReminder', {
      'minutes': minutes,
    });
    if (!mounted) return;
    if (success != true) {
      showError(
        t(
          'Erinnerung nicht aktiviert. Prüfe die Benachrichtigungen in Android.',
          'Reminder not enabled. Check notification settings in Android.',
        ),
      );
      return;
    }
    setState(() => reminder = minutes);
  }

  Widget sectionTitle(String title, IconData icon) => Row(
    children: [
      NordicSymbol(icon, size: 40),
      const SizedBox(width: 10),
      Expanded(
        child: Text(title, style: Theme.of(dialogContext).textTheme.titleLarge),
      ),
    ],
  );

  GuidanceControl guidanceControl() => GuidanceControl(
    language: language,
    enabled: voice,
    audio: rhythmAudio,
    onChange: (enabled, audio) {
      setState(() {
        voice = enabled;
        rhythmAudio = audio;
      });
      settings();
    },
  );

  List<Widget> settingsView() => [
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        panel([
          sectionTitle(
            t('Sprache & Stimme', 'Language & voice'),
            Icons.record_voice_over_outlined,
          ),
          space(),
          NordicSegmented<String>(
            segments: const [
              ButtonSegment(value: 'de', label: Text('DE')),
              ButtonSegment(value: 'en', label: Text('EN')),
            ],
            selected: {language},
            onSelectionChanged: (v) {
              setState(() => language = v.first);
              settings();
            },
          ),
          const SizedBox(height: 10),
          guidanceControl(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t('Vibration', 'Haptics')),
            value: haptics,
            onChanged: (v) {
              setState(() => haptics = v);
              settings();
            },
          ),
          NordicLink(
            icon: Icons.volume_up_outlined,
            label: t('Stimme testen', 'Test voice'),
            onTap: busy
                ? null
                : () => action(() => Device.playCue('welcome', language)),
          ),
        ]),
        panel([
          sectionTitle(
            t('Deine Routine', 'Your routine'),
            Icons.notifications_none_rounded,
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t('Tägliche Erinnerung', 'Daily reminder')),
            subtitle: Text(
              t(
                'Nur auf diesem Telefon. Android kann die Nachricht etwas später anzeigen.',
                'Only on this phone. Android may deliver it a little later.',
              ),
            ),
            value: reminder >= 0,
            onChanged: busy
                ? null
                : (v) => action(() => setReminder(enabled: v)),
          ),
          if (reminder >= 0)
            NordicButton.icon(
              icon: const Icon(Icons.schedule_rounded),
              label: Text(
                '${t("Uhrzeit", "Time")} · ${TimeOfDay(hour: reminder ~/ 60, minute: reminder % 60).format(dialogContext)}',
              ),
              onPressed: busy
                  ? null
                  : () => action(() => setReminder(enabled: true)),
            ),
          const Divider(height: 24),
          Text(
            t('Erscheinungsbild', 'Appearance'),
            style: Theme.of(dialogContext).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          NordicSegmented<ThemeMode>(
            segments: [
              const ButtonSegment(
                value: ThemeMode.system,
                label: Text('System'),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text(t('Hell', 'Light')),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text(t('Dunkel', 'Dark')),
              ),
            ],
            selected: {appearance},
            onSelectionChanged: (v) {
              setState(() => appearance = v.first);
              settings();
            },
          ),
        ]),
        panel([
          sectionTitle(
            t('Easy Hof auf deiner Uhr', 'Easy Hof on your watch'),
            Icons.watch_rounded,
          ),
          space(),
          Text(
            t(
              'Wähle deine Uhr bei Google Play unter „Auf weiteren Geräten installieren“. Nutze dasselbe Google-Konto. Die Apps gleichen Einheiten bei bestehender Verbindung automatisch ab.',
              'In Google Play, select your watch under “Install on more devices”. Use the same Google account. Sessions sync automatically when connected.',
            ),
          ),
          space(),
          NordicButton.icon(
            icon: const Icon(Icons.download_rounded),
            label: Text(t('Uhr-App installieren', 'Install watch app')),
            onPressed: busy
                ? null
                : () => action(() async {
                    await Device.call('openWatchStore');
                  }),
          ),

          space(),
          Text(syncLabel()),
          if (data['lastReceived'] != null)
            Text(
              '${t('Zuletzt empfangen', 'Last received')}: ${dateLabel(data['lastReceived'] as String)}',
            ),
          NordicButton.icon(
            onPressed: busy
                ? null
                : () => action(() async {
                    await Device.call('sync');
                    await refresh();
                  }),
            icon: const Icon(Icons.sync),
            label: Text(t('Synchronisieren', 'Sync now')),
          ),
        ]),
      ],
    ),
    panel([
      sectionTitle('Health Connect', Icons.favorite_border_rounded),
      space(),

      Text(
        t(
          'Optionales Archiv auf deinem Telefon für Trainingszeiten und Pulsverläufe. Temperatur und Atemhaltezeiten bleiben in Easy Hof. Kein Cloud-Konto erforderlich.',
          'Optional archive on your phone for training times and heart-rate traces. Temperature and breath holds stay in Easy Hof. No cloud account required.',
        ),
      ),
      space(),
      Text(healthConnectLabel()),
      space(),
      NordicButton.icon(
        icon: const Icon(Icons.health_and_safety_rounded),
        label: Text(t('Verbinden / Freigabe', 'Connect / permissions')),
        onPressed: busy
            ? null
            : () => action(() async {
                await Device.call('connectHealthConnect');
                await refresh();
              }),
      ),
      if (data['healthConnect'] is Map &&
          data['healthConnect']['enabled'] == true) ...[
        const SizedBox(height: 8),
        NordicButton.icon(
          icon: const Icon(Icons.sync),
          label: Text(t('Archiv aktualisieren', 'Update archive')),
          onPressed: busy
              ? null
              : () => action(() async {
                  await Device.call('syncHealthConnect');
                  await refresh();
                }),
        ),
        const SizedBox(height: 8),
        NordicButton.icon(
          icon: const Icon(Icons.link_off),
          label: Text(t('Verbindung trennen', 'Disconnect')),
          onPressed: busy
              ? null
              : () => action(() async {
                  await Device.call('disconnectHealthConnect');
                  await refresh();
                }),
        ),
      ],
    ]),
    if (!isWear)
      panel([
        Text(
          t('Lokales Backup', 'Local backup'),
          style: const TextStyle(fontSize: 20),
        ),
        space(),
        Text(
          t(
            'Verlauf als JSON-Datei sichern oder wiederherstellen. Gleiche Einheiten werden nicht doppelt importiert.',
            'Save or restore history as a JSON file. Existing sessions are not duplicated.',
          ),
        ),
        NordicButton.icon(
          onPressed: busy
              ? null
              : () => action(() async {
                  await Device.call('exportBackup');
                }),
          icon: const Icon(Icons.file_download_outlined),
          label: Text(t('Exportieren', 'Export')),
        ),
        NordicButton.icon(
          onPressed: busy
              ? null
              : () => action(() async {
                  await Device.call('importBackup');
                  await refresh();
                }),
          icon: const Icon(Icons.file_upload_outlined),
          label: Text(t('Importieren', 'Import')),
        ),
      ]),
    panel([
      Text(
        t('Privat. Übersichtlich. Easy Hof.', 'Private. Simple. Easy Hof.'),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      space(),
      Text(
        t(
          'Trainingsdaten werden lokal gespeichert. Keine Werbung, keine Analyse-Dienste. Temperatur wird manuell eingegeben; Puls benötigt eine kompatible Uhr. Keine medizinische Anwendung und keine offizielle Wim-Hof-App.',
          'Training data is stored locally. No ads or analytics. Temperature is entered manually; heart rate needs a compatible watch. Not a medical app or an official Wim Hof app.',
        ),
      ),
      const SizedBox(height: 8),
      NordicButton.icon(
        icon: const Icon(Icons.privacy_tip_outlined),
        label: Text(t('Datenschutz', 'Privacy policy')),
        onPressed: () => Navigator.of(dialogContext).push(
          MaterialPageRoute<void>(
            builder: (_) => PrivacyPolicy(language: language),
          ),
        ),
      ),
      const Text('Version 1.4.1'),
    ]),
  ];

  String healthConnectLabel() => switch (data['healthConnect'] is Map
      ? data['healthConnect']['state']
      : 'off') {
    'synced' => t('Archiv synchronisiert', 'Archive synchronized'),
    'queued' => t('Archivierung läuft …', 'Archiving …'),
    'permission' => t(
      'Freigabe fehlt oder wurde widerrufen',
      'Permission missing or revoked',
    ),
    'unavailable' => t(
      'Health Connect nicht verfügbar. Bitte in den Android-Einstellungen prüfen.',
      'Health Connect unavailable. Check Android settings.',
    ),
    'error' => t(
      'Archiv konnte nicht aktualisiert werden. Lokale Daten bleiben erhalten.',
      'Could not update archive. Local data is preserved.',
    ),
    _ => t('Nicht verbunden', 'Not connected'),
  };

  String syncLabel() => switch (data['syncStatus']) {
    'queued' => t('Übertragung vorgemerkt', 'Transfer queued'),
    'received' => t('Daten empfangen', 'Data received'),
    'unavailable' => t(
      'Verbindung nicht verfügbar. Daten bleiben lokal.',
      'Connection unavailable. Data stays local.',
    ),
    _ => t('Bereit für Geräte-Sync', 'Ready for device sync'),
  };

  Widget breathingView(BuildContext context) => BreathingPage(
    session: breathing!,
    coldActive: cold != null,
    language: language,
    voice: voice,
    error: completing && (saving || pendingBreathing == null) ? null : error,
    pendingSave: completing,
    heartRate:
        data['breathingPulse'] is Map &&
            data['breathingPulse']['id'] == breathingId
        ? Map<String, dynamic>.from(data['breathingPulse'] as Map)
        : null,
    onToggleVoice: () => action(() async {
      setState(() => voice = !voice);
      if (!voice) {
        await Device.call('stopSpeech');
      } else {
        lastCue = null;
        cue();
      }
      await settings();
    }),
    onTogglePause: () {
      if (completing) return;
      if (cold != null) {
        showError(
          t(
            'Kältetraining läuft. Atme normal weiter und beende die Atemübung.',
            'Cold training is active. Breathe normally and finish the breathing session.',
          ),
        );
        return;
      }
      setState(() {
        if (breathing!.paused) {
          breathing!.resume();
        } else {
          breathing!.paused = true;
        }
        lastTick = elapsed;
      });
      sendBreathingPulse();
      if (breathing!.paused) {
        Device.call('stopSpeech');
      } else {
        lastCue = null;
        cue();
      }
    },
    onBreatheAgain: () => changePhase((b) => b.breatheAgain()),
    onStartHold: () => changePhase((b) => b.startHold()),
    onExhale: () => changePhase((b) => b.exhale()),
    onRetry: () => action(saveBreathing),
    onDiscard: () => action(() async {
      if (pendingBreathing == null || saving) return;
      if (await confirm(
            t('Einheit verwerfen?', 'Discard session?'),
            t(
              'Die ungespeicherten Daten dieser Einheit gehen verloren.',
              'Unsaved data from this session will be lost.',
            ),
            accept: t('Verwerfen', 'Discard'),
          ) &&
          mounted) {
        setState(() {
          pendingBreathing = null;
          completing = false;
          breathing = null;
          page = _Page.breathing;
          error = null;
        });
      } else if (pendingBreathing != null) {
        showError(
          t(
            'Speichern fehlgeschlagen. Bitte erneut speichern.',
            'Save failed. Please retry.',
          ),
        );
      }
    }),
    onFinish: () => action(() async {
      if (completing) return;
      breathing!.paused = true;
      sendBreathingPulse();
      await Device.call('stopSpeech');
      setState(() {});
      if (await confirm(
        t('Einheit beenden?', 'End session?'),
        t(
          'Abgeschlossene Runden werden gespeichert.',
          'Completed rounds will be saved.',
        ),
        accept: t('Beenden', 'Finish'),
      )) {
        await finishBreathing(interrupted: true);
      }
    }),
  );
}

// Keep dialog and theme lookups under MaterialApp without a global navigator.
class _HomeScope extends StatelessWidget {
  const _HomeScope({required this.owner});
  final _EasyHofState owner;
  @override
  Widget build(BuildContext context) {
    owner.dialogContext = context;
    return owner.content(context);
  }
}
