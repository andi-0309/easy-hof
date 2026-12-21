import 'dart:math' as math;
import 'package:flutter/material.dart';

/// The four practice symbols share a 24-point grid with the wordmark.
/// Other actions keep their familiar platform pictograms.
class HofGlyph extends StatelessWidget {
  const HofGlyph(this.icon, {super.key, this.size, this.color});

  final IconData icon;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final ink = color ?? theme.color ?? Theme.of(context).colorScheme.onSurface;
    final side = size ?? theme.size ?? 24;
    if (!const [
      Icons.air_rounded,
      Icons.ac_unit_rounded,
      Icons.wb_twilight_rounded,
      Icons.insights_rounded,
      Icons.menu_book_outlined,
    ].contains(icon)) {
      return Icon(icon, size: side, color: ink);
    }
    return CustomPaint(
      size: Size.square(side),
      painter: _GlyphPainter(icon, ink),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.icon, this.color);
  final IconData icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24);
    final pen = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    if (icon == Icons.air_rounded) {
      canvas.drawPath(
        Path()
          ..moveTo(3.2, 8.5)
          ..lineTo(11, 8.5)
          ..cubicTo(16.7, 8.5, 14.1, .4, 10.1, 4.1)
          ..moveTo(1.7, 12.4)
          ..lineTo(19, 12.4)
          ..cubicTo(24, 12.4, 22.7, 5.3, 18.5, 7.3)
          ..moveTo(5.5, 16.3)
          ..lineTo(14.1, 16.3)
          ..cubicTo(19.2, 16.3, 17.4, 23.8, 13.2, 20.2),
        pen,
      );
    } else if (icon == Icons.ac_unit_rounded) {
      canvas.translate(12, 12);
      final branch = Path()
        ..moveTo(0, 0)
        ..lineTo(0, -10.7)
        ..moveTo(-2.6, -8)
        ..lineTo(0, -5.5)
        ..lineTo(2.6, -8);
      for (var i = 0; i < 6; i++) {
        canvas.drawPath(branch, pen..strokeWidth = 1.65);
        canvas.rotate(math.pi / 3);
      }
    } else if (icon == Icons.wb_twilight_rounded) {
      canvas.drawArc(
        const Rect.fromLTWH(6, 8.5, 12, 12),
        math.pi,
        math.pi,
        false,
        pen,
      );
      canvas.drawPath(
        Path()
          ..moveTo(1.5, 14.7)
          ..lineTo(22.5, 14.7)
          ..moveTo(4.5, 18.3)
          ..lineTo(19.5, 18.3)
          ..moveTo(9.2, 21.5)
          ..lineTo(14.8, 21.5),
        pen,
      );
      for (var i = 0; i < 5; i++) {
        final angle = math.pi * (1.1 + i * .2);
        const center = Offset(12, 14.5);
        canvas.drawLine(
          center + Offset.fromDirection(angle, 8.8),
          center + Offset.fromDirection(angle, 10.8),
          pen,
        );
      }
    } else if (icon == Icons.insights_rounded) {
      canvas.drawPath(
        Path()
          ..moveTo(3.2, 18.5)
          ..lineTo(3.2, 12.5)
          ..moveTo(9, 18.5)
          ..lineTo(9, 7)
          ..moveTo(14.8, 18.5)
          ..lineTo(14.8, 10.5)
          ..moveTo(20.6, 18.5)
          ..lineTo(20.6, 4),
        pen..strokeWidth = 2.6,
      );
    } else {
      for (final sign in [-1, 1]) {
        canvas.save();
        canvas.translate(12, 0);
        canvas.scale(sign.toDouble(), 1);
        canvas.drawPath(
          Path()
            ..moveTo(0, 6.6)
            ..quadraticBezierTo(4, 3.8, 10, 5.2)
            ..lineTo(10, 18.4)
            ..quadraticBezierTo(4, 17, 0, 20)
            ..close(),
          pen,
        );
        canvas.restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.icon != icon;
}
