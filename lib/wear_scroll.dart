import 'dart:async';
import 'package:flutter/material.dart';
import 'rotary.dart';
import 'water_lock.dart';

/// Only the top route consumes the crown, including confirmation text.
class WearScroll extends StatefulWidget {
  const WearScroll({super.key, required this.children, this.padding});
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;
  static Stream<double> get events => Rotary.events;
  @override
  State<WearScroll> createState() => _WearScrollState();
}

class _WearScrollState extends State<WearScroll> {
  final controller = ScrollController(keepScrollOffset: false);
  StreamSubscription<double>? subscription;
  bool locked = false;
  bool showIndicator = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    locked = WearWaterLock.lockedOf(context);
  }

  @override
  void initState() {
    super.initState();
    subscription = WearScroll.events.listen((delta) {
      if (!mounted ||
          locked ||
          !controller.hasClients ||
          !controller.position.hasContentDimensions ||
          ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      final position = controller.position;
      controller.jumpTo(
        (controller.offset + delta).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
      );
    });
  }

  @override
  void dispose() {
    subscription?.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => NotificationListener<ScrollMetricsNotification>(
    onNotification: (event) {
      if (event.depth != 0) return false;
      final m = event.metrics;
      // The trailing inset alone can scroll a few pixels on a circular face.
      final show =
          m.maxScrollExtent - m.minScrollExtent > m.viewportDimension * .12;
      if (showIndicator != show) setState(() => showIndicator = show);
      return false;
    },
    child: CustomPaint(
      foregroundPainter: showIndicator
          ? _CrownIndicator(controller, Theme.of(context).colorScheme.primary)
          : null,
      child: ListView(
        controller: controller,
        padding: widget.padding,
        children: widget.children,
      ),
    ),
  );
}

/// A short arc follows the bezel without covering the text or touch targets.
class _CrownIndicator extends CustomPainter {
  _CrownIndicator(this.controller, this.color) : super(repaint: controller);
  final ScrollController controller;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (!controller.hasClients || !controller.position.hasContentDimensions) {
      return;
    }
    final position = controller.position;
    final extent = position.maxScrollExtent - position.minScrollExtent;
    if (extent <= 0 || size.shortestSide < 12) return;
    final progress = ((position.pixels - position.minScrollExtent) / extent)
        .clamp(0, 1);
    final fraction =
        (position.viewportDimension / (extent + position.viewportDimension))
            .clamp(.15, .80);
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.shortestSide / 2 - 5,
    );
    final track = Paint()
      ..color = color.withValues(alpha: .25)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;
    canvas.drawArc(rect, -.5, 1, false, track);
    canvas.drawArc(
      rect,
      -.5 + progress * (1 - fraction),
      fraction,
      false,
      track..color = color,
    );
  }

  @override
  bool shouldRepaint(_CrownIndicator old) =>
      old.controller != controller || old.color != color;
}
