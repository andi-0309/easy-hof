import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'rotary.dart';

/// A deliberate hold is available only on watches reporting no rotary input.
class WearWaterLock extends StatefulWidget {
  const WearWaterLock({
    super.key,
    required this.activeId,
    required this.child,
    this.language = 'en',
    this.haptics = true,
    this.allowTouchUnlock = false,
  });
  final String? activeId;
  final Widget child;
  final String language;
  final bool haptics;
  final bool allowTouchUnlock;

  /// Room for the lock and crown hint or the unlocked recording buttons.
  static const controlsFraction = .36;
  static bool lockedOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_WaterLockScope>()?.locked ??
      false;
  static VoidCallback? relockOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_WaterLockScope>()?.relock;
  @override
  State<WearWaterLock> createState() => _WearWaterLockState();
}

class _WearWaterLockState extends State<WearWaterLock>
    with WidgetsBindingObserver {
  static const _holdDuration = Duration(seconds: 3);
  static const _tick = Duration(milliseconds: 50);
  late bool locked;
  double progress = 0;
  Timer? reset;
  StreamSubscription<double>? subscription;
  final _lockIcon = GlobalKey();
  final _pointers = <int>{};
  Timer? _hold;
  int? _holdingPointer;
  Offset _origin = Offset.zero;
  bool _waitForRelease = false;
  ModalRoute<dynamic>? _route;
  bool get _current => _route?.isCurrent != false;
  bool _foreground = true;
  bool _tracking = false;

  @override
  void initState() {
    super.initState();
    locked = widget.activeId != null;
    final binding = WidgetsBinding.instance;
    _foreground =
        binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
    binding.addObserver(this);
    _trackTouches(widget.allowTouchUnlock && locked);
    subscription = Rotary.events.listen((delta) {
      if (!mounted || !locked || !_current) {
        return;
      }
      reset?.cancel();
      setState(() {
        // A partial touch must not reduce the amount of crown movement required.
        _cancelHold();
        progress = (progress + delta.abs() / 240).clamp(0, 1);
        if (progress >= 1) _unlock();
      });
      if (!locked) return;
      reset = Timer(const Duration(seconds: 3), () {
        if (mounted && locked) setState(() => progress = 0);
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    if (!_current) _cancelHold();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground && widget.allowTouchUnlock) {
      setState(() {
        _cancelHold();
        _pointers.clear();
        _waitForRelease = false;
      });
    }
  }

  void _cancelHold() {
    if (_hold == null) return;
    _hold!.cancel();
    _hold = null;
    _holdingPointer = null;
    progress = 0;
  }

  void _unlock() {
    _cancelHold();
    locked = false;
    progress = 0;
    _waitForRelease = _pointers.isNotEmpty;
    if (widget.haptics) HapticFeedback.selectionClick();
  }

  bool _onLock(Offset point) {
    final box = _lockIcon.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return false;
    final center = box.localToGlobal(box.size.center(Offset.zero));
    return (center - point).distance <= 22;
  }

  void _trackTouches(bool enabled) {
    if (enabled == _tracking) return;
    _tracking = enabled;
    final router = WidgetsBinding.instance.pointerRouter;
    if (enabled) {
      router.addGlobalRoute(_pointer);
    } else {
      router.removeGlobalRoute(_pointer);
      _cancelHold();
      _pointers.clear();
      _waitForRelease = false;
    }
  }

  // Observe the whole surface: a second finger outside the lock or the
  // circular viewport must cancel the gesture, too.
  void _pointer(PointerEvent event) {
    if (!mounted || !_tracking) return;
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      _pointers.remove(event.pointer);
      if (event.pointer == _holdingPointer) setState(_cancelHold);
      if (_waitForRelease && _pointers.isEmpty) {
        setState(() => _waitForRelease = false);
      }
      return;
    }
    if (event is PointerDownEvent) _pointers.add(event.pointer);
    if (!locked || !_current || !_foreground) return;
    if (_pointers.length != 1) {
      if (_hold != null) setState(_cancelHold);
      return;
    }
    if (event is PointerMoveEvent && event.pointer == _holdingPointer) {
      if ((event.position - _origin).distance > 8 || !_onLock(event.position)) {
        setState(_cancelHold);
      }
    }
    if (event is! PointerDownEvent || !_onLock(event.position)) return;
    reset?.cancel();
    _origin = event.position;
    _holdingPointer = event.pointer;
    setState(() => progress = 0);
    _hold = Timer.periodic(_tick, (timer) {
      if (!mounted || timer != _hold) return;
      final elapsed = _tick * timer.tick;
      setState(() {
        if (!_foreground || !_current || !locked || !widget.allowTouchUnlock) {
          _cancelHold();
        } else if (elapsed >= _holdDuration) {
          _unlock();
        } else {
          progress = elapsed.inMilliseconds / _holdDuration.inMilliseconds;
        }
      });
    });
  }

  void relock() {
    if (widget.activeId == null) return;
    setState(() {
      locked = true;
      progress = 0;
    });
    if (widget.haptics) HapticFeedback.selectionClick();
  }

  @override
  void didUpdateWidget(covariant WearWaterLock oldWidget) {
    super.didUpdateWidget(oldWidget);
    _trackTouches(widget.allowTouchUnlock && widget.activeId != null);
    if (oldWidget.activeId != widget.activeId) {
      _cancelHold();
      locked = widget.activeId != null;
      progress = 0;
      reset?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _trackTouches(false);
    reset?.cancel();
    subscription?.cancel();
    super.dispose();
  }

  Widget indicator(BuildContext context) {
    final de = widget.language == 'de';
    final color = Theme.of(context).colorScheme.primary;
    final ring = SizedBox.square(
      key: _lockIcon,
      dimension: 40,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: progress,
            color: color,
            strokeWidth: 3,
            strokeCap: StrokeCap.round,
            backgroundColor: color.withValues(alpha: .28),
          ),
          Icon(Icons.lock_rounded, size: 23, color: color),
        ],
      ),
    );
    final instruction = Text(
      widget.allowTouchUnlock
          ? (de ? '3 s halten' : 'Hold 3 sec')
          : (de ? 'Krone drehen' : 'Turn crown'),
      style: Theme.of(context).textTheme.labelLarge!.copyWith(
        color: color,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
    return Semantics(
      excludeSemantics: true,
      label: de ? 'Wassersperre' : 'Water lock',
      hint: widget.allowTouchUnlock
          ? (de
                ? 'Schloss zum Entsperren 3 Sekunden gedrückt halten'
                : 'Hold the lock for 3 seconds to unlock')
          : (de ? 'Krone zum Entsperren drehen' : 'Rotate the crown to unlock'),
      value: '${(progress * 100).round()}%',
      child: Column(
        children: [
          Expanded(flex: 5, child: FittedBox(child: ring)),
          Expanded(
            flex: 3,
            child: FittedBox(fit: BoxFit.scaleDown, child: instruction),
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _WaterLockScope(
    locked: locked,
    relock: widget.activeId == null ? null : relock,
    child: Stack(
      children: [
        IgnorePointer(
          ignoring: locked || _waitForRelease,
          child: PopScope(canPop: !locked, child: widget.child),
        ),
        if (locked)
          Positioned.fill(
            child: IgnorePointer(
              child: FractionallySizedBox(
                alignment: Alignment.bottomCenter,
                heightFactor: WearWaterLock.controlsFraction,
                widthFactor: .53,
                child: indicator(context),
              ),
            ),
          ),
      ],
    ),
  );
}

class _WaterLockScope extends InheritedWidget {
  const _WaterLockScope({
    required this.locked,
    required this.relock,
    required super.child,
  });
  final bool locked;
  final VoidCallback? relock;
  @override
  bool updateShouldNotify(_WaterLockScope oldWidget) =>
      oldWidget.locked != locked || oldWidget.relock != relock;
}
