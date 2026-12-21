enum BreathPhase {
  ready,
  countdown,
  inhale,
  exhale,
  retention,
  recovery,
  rest,
  done,
}

/// Deterministic session clock. Only active foreground time is advanced.
class BreathingSession {
  BreathingSession({this.rounds = 3, this.breaths = 30, this.cycleSeconds = 6});
  final int rounds;
  final int breaths;
  final int cycleSeconds;
  BreathPhase phase = BreathPhase.ready;
  int round = 1;
  int breath = 1;
  int phaseMs = 0;
  int totalMs = 0;
  bool paused = false;
  final List<int> retentions = [];

  void start() {
    if (phase != BreathPhase.ready) return;
    phase = BreathPhase.countdown;
  }

  bool get isFinalExhale => phase == BreathPhase.exhale && breath == breaths;

  bool get restartsRound => phase == BreathPhase.retention || isFinalExhale;

  /// Never ask someone to resume a breath hold after breathing normally
  /// during an interruption. Only a deliberate breatheAgain records a hold.
  void resume() {
    if (!paused || phase == BreathPhase.done) return;
    paused = false;
    if (restartsRound) breath = 1;
    switch (phase) {
      case BreathPhase.countdown:
      case BreathPhase.inhale:
      case BreathPhase.exhale:
      case BreathPhase.retention:
        phase = BreathPhase.countdown;
        phaseMs = 0;
      case BreathPhase.recovery:
        exhale();
      case BreathPhase.rest:
        phaseMs = 0;
      default:
        break;
    }
  }

  int? get phaseLimit => switch (phase) {
    BreathPhase.countdown => 3000,
    BreathPhase.inhale => cycleSeconds * 500,
    BreathPhase.exhale => isFinalExhale ? 6000 : cycleSeconds * 500,
    BreathPhase.recovery => 15000,
    BreathPhase.rest => 5000,
    _ => null,
  };

  void advance(int milliseconds) {
    if (milliseconds <= 0 ||
        paused ||
        phase == BreathPhase.ready ||
        phase == BreathPhase.done) {
      return;
    }
    totalMs += milliseconds;
    phaseMs += milliseconds;
    while (phaseLimit != null && phaseMs >= phaseLimit!) {
      phaseMs -= phaseLimit!;
      switch (phase) {
        case BreathPhase.countdown:
          phase = BreathPhase.inhale;
        case BreathPhase.inhale:
          phase = BreathPhase.exhale;
        case BreathPhase.exhale:
          if (breath == breaths) {
            phase = BreathPhase.retention;
          } else {
            breath++;
            phase = BreathPhase.inhale;
          }
        case BreathPhase.recovery:
          phase = BreathPhase.rest;
        case BreathPhase.rest:
          if (round == rounds) {
            totalMs -= phaseMs; // The final tick can extend beyond the session.
            phase = BreathPhase.done;
            phaseMs = 0;
          } else {
            round++;
            breath = 1;
            phase = BreathPhase.inhale;
          }
        default:
          break;
      }
    }
  }

  /// The final cue gives time to exhale gently. Users can finish it earlier.
  void startHold() {
    if (!isFinalExhale || paused) return;
    phase = BreathPhase.retention;
    phaseMs = 0;
  }

  void breatheAgain() {
    if (phase != BreathPhase.retention || paused) return;
    retentions.add(phaseMs);
    phaseMs = 0;
    phase = BreathPhase.recovery;
  }

  void exhale() {
    if (phase != BreathPhase.recovery || paused) return;
    phase = BreathPhase.rest;
    phaseMs = 0;
  }
}

String durationLabel(int milliseconds) {
  final seconds = milliseconds ~/ 1000;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
