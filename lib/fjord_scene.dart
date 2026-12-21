import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The same 72-unit crop as assets/icon/easy-hof.svg and the Android launcher.
class EasyHofMark extends StatelessWidget {
  const EasyHofMark({super.key, this.size = 34});
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(size * .30),
      child: CustomPaint(
        size: Size.square(size),
        painter: const _MarkPainter(),
      ),
    ),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / 72, size.height / 72);
    canvas.translate(-18, -18);
    canvas.drawColor(const Color(0xFFE6F4F7), BlendMode.srcOver);
    canvas.drawCircle(
      const Offset(68, 40),
      10.8,
      paint..color = const Color(0xFFFF994C),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 80)
        ..lineTo(42, 35)
        ..quadraticBezierTo(44, 32.6, 46, 35)
        ..lineTo(91, 88)
        ..lineTo(91, 108)
        ..lineTo(0, 108)
        ..close(),
      paint..color = const Color(0xFF0C5267),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 66)
        ..quadraticBezierTo(20, 54, 49, 66)
        ..cubicTo(76, 77, 88, 48, 108, 48)
        ..lineTo(108, 108)
        ..lineTo(0, 108)
        ..close(),
      paint..color = const Color(0xFF38A5B6),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}

/// The full panorama leaves the upper sky open for the home page title.
/// The focus exercise uses a tighter crop, with a moving sun.
class FjordScene extends StatelessWidget {
  const FjordScene({super.key, this.sunrise = .55, this.hero = false});
  final double sunrise;
  final bool hero;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _FjordPainter(
          dark: Theme.of(context).brightness == Brightness.dark,
          sunrise: MediaQuery.disableAnimationsOf(context) ? .55 : sunrise,
          hero: hero,
        ),
        size: Size.infinite,
      ),
    ),
  );
}

class _FjordPainter extends CustomPainter {
  const _FjordPainter({
    required this.dark,
    required this.sunrise,
    required this.hero,
  });
  final bool dark, hero;
  final double sunrise;

  Color tone(int day, int night) => Color(dark ? night : day);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    // The panorama is composed on a 400 × 400 grid. Keep the solar disc
    // circular even on tablets and in the short landscape crop.
    final sx = size.width / 400;
    final sy = size.height / (hero ? 400 : 260);
    final top = hero ? 0.0 : 140.0;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(sx, sy);
    canvas.translate(0, -top);

    final paint = Paint();
    // A fixed seed keeps the forest and ripples still as the sun rises.
    final random = math.Random(428);
    double noise() => random.nextDouble();
    void layer(Color color, List<double> outline) {
      final path = Path()..moveTo(outline[0], outline[1]);
      for (var i = 2; i < outline.length; i += 2) {
        path.lineTo(outline[i], outline[i + 1]);
      }
      canvas.drawPath(path..close(), paint..color = color);
    }

    void wash(double y1, double y2, List<Color> colors, {List<double>? stops}) {
      final box = Rect.fromLTRB(0, y1, 400, y2);
      canvas.drawRect(
        box,
        paint
          ..color = Colors.white
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
            stops: stops,
          ).createShader(box),
      );
      paint.shader = null;
    }

    void glow(Offset center, double radius, Color color) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawCircle(
        center,
        radius,
        paint
          ..color = Colors.white
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(rect),
      );
      paint.shader = null;
    }

    final sky = tone(0xFFEDF6FA, 0xFF081928);
    wash(
      0,
      300,
      [
        sky,
        tone(0xFFE1F2F9, 0xFF0D273D),
        tone(0xFFB3DEEE, 0xFF17415A),
        tone(0xFFFFE6C6, 0xFF64778A),
        tone(0xFFFFB68A, 0xFFDD8565),
      ],
      stops: const [0, .38, .59, .79, 1],
    );
    if (dark) {
      final starlight = math.Random(428);
      for (var i = 0; i < 80; i++) {
        final x = starlight.nextDouble() * 400,
            y = starlight.nextDouble() * 221;
        canvas.drawCircle(
          Offset(x, y),
          .25 + starlight.nextDouble() * .69,
          paint
            ..color = Colors.white.withValues(
              alpha: .2 + starlight.nextDouble() * .55,
            ),
        );
      }
    }

    // Keep the entire disc inside the short crop when the minute ends.
    final sunY = hero ? 218 - sunrise * 56 : 214 - sunrise * 38;
    const sunX = 267.0;
    final center = Offset(sunX, sunY);
    canvas.save();
    canvas.translate(sunX, sunY);
    canvas.scale(sy / sx, 1);
    glow(Offset.zero, 150, tone(0xFFFFD6A3, 0x88EE845E));
    glow(Offset.zero, 90, tone(0xFFFFEBC3, 0xB3FFC684));
    glow(Offset.zero, 58, tone(0xFFFFF3D0, 0x99FFCB81));
    const radius = 33.0;
    canvas.drawCircle(
      Offset.zero,
      radius,
      paint
        ..color = Colors.white
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tone(0xFFFFE18A, 0xFFFFE7AA), tone(0xFFFF8944, 0xFFFF9351)],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius)),
    );
    paint.shader = null;
    canvas.restore();

    final cloud = tone(0x99FFFFFF, 0x2BBBDADD);
    layer(cloud, const [
      0,
      170,
      34,
      168,
      61,
      169,
      91,
      167,
      130,
      169,
      80,
      171,
      40,
      171,
      0,
      174,
    ]);
    layer(cloud, const [104, 201, 137, 199, 144, 200, 176, 199, 155, 201]);
    layer(cloud, const [
      306,
      180,
      335,
      178,
      348,
      179,
      392,
      176,
      400,
      176,
      400,
      182,
      380,
      180,
      368,
      181,
    ]);
    layer(tone(0x66FFF8E3, 0x40FFE1C1), const [
      202,
      210,
      235,
      207,
      265,
      208,
      286,
      207,
      328,
      208,
      303,
      210,
    ]);
    for (final (x, y, s, angle) in const [
      (182.0, 183.0, .95, .18),
      (198.0, 173.0, .64, -.17),
      (208.0, 187.0, .46, .12),
    ]) {
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(s);
      canvas.rotate(angle);
      canvas.drawPath(
        Path()
          ..moveTo(-8, -3)
          ..quadraticBezierTo(-3, -4, 0, -1)
          ..quadraticBezierTo(3, -5, 9, -4)
          ..quadraticBezierTo(3, -3, 0, 1.5)
          ..quadraticBezierTo(-2, -1.7, -8, -3),
        paint..color = tone(0xFF275771, 0xFFDCEBF0),
      );
      canvas.restore();
    }

    // Keep x/y coordinates paired in the hand-drawn ridgelines.
    // dart format off
    // A chain of pale distant summits catches the light through the pass.
    layer(tone(0xFFBFD0D9, 0xFF637486), const [
      0, 252,  76, 224,  99, 228,  129, 205,  137, 212,  145, 213,  168, 231,
      183, 224,  201, 239,  209, 238,  230, 226,  238, 232,  247, 228,
      262, 238,  288, 217,  306, 226,  329, 201,  358, 223,  400, 213,
      400, 291,  0, 291,
    ]);
    layer(tone(0xFFFFF4E4, 0xFFB8B8BF), const [
      185, 244,  209, 238,  230, 226,  238, 232,  247, 228,  257, 236,
      248, 231,  240, 236,  231, 230,  226, 236,  227, 231,  216, 238,
    ]);
    layer(tone(0xFF91B7CB, 0xFF3B6078), const [
      0, 226,  46, 204,  100, 236,  131, 219,  164, 243,  181, 237,  201, 248,
      213, 245,  239, 258,  249, 249,  268, 257,  307, 232,  400, 252,
      400, 290,  0, 290,
    ]);
    layer(tone(0xFFC9DFE5, 0xFF7291A0), const [
      131, 219,  164, 243,  181, 237,  200, 248,  180, 242,  170, 251,
      171, 244,  157, 252,  160, 244,  149, 239,  151, 244,  136, 231,
      141, 233,
    ]);
    final snow = tone(0xFFFFFAEE, 0xFFB6CFDC);
    final ice = tone(0xFFCDE6EE, 0xFF6D96B1);
    final glacial = tone(0xFF8DC5D7, 0xFF467188);
    final shade = tone(0xFF437F9E, 0xFF1F455E);
    final cliff = tone(0xFF286785, 0xFF132E47);

    // Left massif. The sunlit eastern face breaks into long granite fins.
    layer(glacial, const [
      0, 214,  18, 196,  29, 200,  45, 189,  50, 191,  66, 180,  72, 182,
      86, 197,  95, 210,  108, 214,  119, 224,  129, 226,  156, 247,
      181, 258,  198, 269,  215, 272,  238, 290,  0, 290,
    ]);
    layer(shade, const [
      0, 214,  18, 196,  29, 200,  45, 189,  50, 191,  66, 180,  62, 203,
      54, 219,  58, 214,  54, 228,  72, 214,  51, 245,  23, 274,  0, 270,
    ]);
    layer(ice, const [
      0, 214,  18, 196,  29, 200,  45, 189,  50, 191,  66, 180,  56, 203,
      42, 214,  47, 203,  38, 206,  26, 218,  29, 208,  11, 215,  15, 207,
    ]);
    layer(snow, const [
      18, 196,  29, 200,  45, 189,  50, 191,  66, 180,  72, 182,  86, 197,
      95, 210,  108, 214,  119, 224,  129, 226,  156, 247,  131, 234,
      138, 242,  118, 231,  107, 219,  93, 215,  104, 234,  86, 216,  80, 204,
      80, 215,  72, 208,  87, 235,  65, 214,  70, 215,  63, 209,  66, 201,
      61, 203,  66, 183,  54, 196,  41, 204,  46, 193,  29, 204,
    ]);
    layer(ice, const [
      68, 184,  82, 199,  78, 198,  83, 209,  72, 199,
    ]);
    layer(shade, const [
      91, 219,  108, 240,  103, 231,  125, 251,  151, 264,  146, 277,
      105, 256,  111, 254,
    ]);
    layer(ice, const [
      71, 222,  79, 228,  96, 247,  78, 233,  81, 240,  63, 218,
    ]);
    layer(cliff, const [
      0, 221,  12, 214,  16, 218,  44, 202,  25, 224,  35, 220,  22, 238,
      50, 221,  11, 262,  0, 263,
    ]);
    layer(shade, const [
      28, 251,  54, 237,  82, 245,  107, 261,  120, 262,  165, 286,  85, 290,
      0, 277,
    ]);

    // Broken snow fields on the opposite wall.
    layer(glacial, const [
      211, 289,  238, 274,  259, 269,  285, 245,  302, 238,  321, 218,
      334, 215,  345, 202,  355, 200,  372, 182,  379, 186,  389, 199,
      400, 205,  400, 290,
    ]);
    layer(shade, const [
      372, 182,  379, 186,  389, 199,  400, 205,  400, 290,  273, 290,
      325, 246,  349, 237,  334, 253,  357, 233,  378, 205,
    ]);
    layer(ice, const [
      322, 218,  345, 202,  355, 200,  372, 182,  379, 186,  389, 199,
      400, 205,  400, 220,  385, 205,  392, 220,  374, 204,  369, 213,
      366, 208,  354, 220,  356, 212,
    ]);
    layer(snow, const [
      272, 258,  285, 245,  302, 238,  321, 218,  334, 215,  345, 202,
      355, 200,  372, 182,  364, 206,  357, 205,  343, 222,  354, 215,
      334, 237,  337, 225,  346, 212,  325, 223,  317, 236,  318, 228,
      300, 245,  304, 239,
    ]);
    layer(shade, const [
      315, 236,  309, 247,  327, 238,  315, 256,  264, 278,  290, 255,
      292, 259,
    ]);
    layer(cliff, const [
      400, 211,  378, 236,  366, 239,  375, 229,  311, 269,  292, 289,
      400, 290,
    ]);

    // dart format on
    final mist = tone(0xFFC9E7E8, 0xFF66899F);
    wash(225, 289, [mist.withValues(alpha: 0), mist.withValues(alpha: .93)]);
    glow(center, 108, tone(0x45FFE3AD, 0x22F9A46E));
    layer(tone(0xFF5D97AC, 0xFF29526A), const [
      0,
      241,
      53,
      231,
      84,
      252,
      136,
      263,
      172,
      280,
      207,
      282,
      225,
      290,
      0,
      290,
    ]);
    layer(tone(0xFF427F99, 0xFF194159), const [
      400,
      230,
      349,
      251,
      327,
      269,
      297,
      276,
      276,
      286,
      252,
      289,
      400,
      290,
    ]);

    // Warm sky reflection, cooler mirrored peaks and fine horizontal ripples.
    wash(289, 400, [
      tone(0xFFD8EEEE, 0xFF638099),
      tone(0xFF88CFDF, 0xFF1F5C78),
      tone(0xFF4497BB, 0xFF10425D),
    ]);
    canvas.save();
    canvas.clipRect(const Rect.fromLTRB(0, 289, 400, 400));
    canvas.translate(259, 301);
    canvas.scale(.56, 1);
    glow(Offset.zero, 150, tone(0xCCFFE9C0, 0x7CE69874));
    canvas.restore();
    final mirrored = tone(0x754F9AB9, 0x6B143B50);
    layer(mirrored, const [
      0,
      289,
      179,
      289,
      218,
      294,
      172,
      300,
      180,
      303,
      132,
      315,
      142,
      320,
      86,
      361,
      0,
      378,
    ]);
    layer(mirrored, const [
      400,
      289,
      272,
      289,
      310,
      294,
      287,
      298,
      336,
      313,
      327,
      316,
      368,
      342,
      400,
      352,
    ]);
    for (var i = 0; i < 110; i++) {
      final depth = noise();
      final x = noise() * 400;
      final y = 290 + depth * 110;
      final width = (3 + noise() * 48) * (.15 + depth);
      layer(i.isEven ? const Color(0x44FFFFFF) : const Color(0x22114764), [
        x,
        y,
        x + width,
        y - .6,
        x + width * .8,
        y + .5,
        x + width * .2,
        y + .35,
      ]);
    }
    for (var i = 0; i < 62; i++) {
      final depth = math.pow(i / 62, 1.33).toDouble();
      final x = 254 - 8 * depth + (noise() - .5) * (28 + depth * 95);
      final y = 290 + depth * 110;
      final width = (3 + noise() * 13) * (.75 + depth);
      layer(
        i.isEven ? tone(0xEFFFF5D3, 0xBFFFD9A0) : tone(0xB3FFD69B, 0xAAFFA267),
        [
          x - width,
          y,
          x + width,
          y - .7,
          x + width * .6,
          y + .6,
          x - width * .22,
          y + 1.5 * depth + .4,
        ],
      );
    }

    // Serrated spruce silhouettes, drawn as one path per group. Broken
    // branch tips distinguish the foreground trees from the distant canopy.
    void spruce(Path forest, double x, double foot, double h) {
      final lean = (noise() - .5) * h * .05;
      final crown = foot - h;
      final width = h * (.115 + noise() * .07);
      final count = h > 50
          ? 13
          : h > 25
          ? 8
          : 4;
      for (final sign in [-1, 1]) {
        final points = <Offset>[Offset(x + lean, crown)];
        for (var j = 1; j <= count; j++) {
          final t = j / count;
          final r = width * (.10 + .9 * t) * (.68 + .32 * noise()) * sign;
          final mid = x + lean * (1 - t);
          final tipY = crown + h * (.07 + .88 * t + noise() * .04);
          if (h > 40) {
            points.add(Offset(mid + r * .64, tipY - h * .056));
            points.add(Offset(mid + r * .87, tipY - h * .033));
            points.add(Offset(mid + r * .79, tipY - h * .034));
          }
          points.add(Offset(mid + r, tipY));
          points.add(Offset(mid + r * .43, tipY - h * .03));
        }
        points.add(Offset(x, foot));
        forest.addPolygon(sign > 0 ? points : points.reversed.toList(), true);
      }
      forest.addRect(
        Rect.fromLTRB(
          x - h * .012,
          foot - h * .2,
          x + h * .012,
          foot + h * .05,
        ),
      );
    }

    // Each shelf projects a little farther out into the lake than the next.
    void shore(Color color, List<double> bank, double maxPine, double spacing) {
      final forest = Path();
      for (var i = 2; i < bank.length; i += 2) {
        final x1 = bank[i - 2],
            x2 = bank[i],
            y1 = bank[i - 1],
            y2 = bank[i + 1];
        final n = ((x2 - x1).abs() / spacing).ceil();
        for (var j = 0; j < n; j++) {
          final t = (j + noise()) / n;
          final x = x1 + (x2 - x1) * t;
          final distance =
              (x - bank[bank.length - 2]).abs() /
              (bank.first - bank[bank.length - 2]).abs();
          final height = 1 + maxPine * distance * (.24 + .76 * noise());
          spruce(forest, x, y1 + (y2 - y1) * t + height * .05, height);
        }
      }
      layer(color, [...bank, bank.first, bank.last]);
      canvas.drawPath(forest, paint..color = color);
    }

    shore(
      tone(0xFF2F7088, 0xFF18415A),
      const [0, 232, 46, 256, 84, 270, 114, 275, 153, 290, 197, 294],
      11,
      2.1,
    );
    shore(
      tone(0xFF245F7B, 0xFF113249),
      const [
        400,
        242,
        376,
        259,
        362,
        264,
        347,
        280,
        318,
        290,
        303,
        295,
        269,
        298,
      ],
      14,
      2,
    );
    layer(tone(0x5832758E, 0x70052035), const [
      0,
      306,
      163,
      306,
      126,
      311,
      154,
      313,
      91,
      320,
      129,
      324,
      76,
      338,
      0,
      344,
    ]);
    shore(
      tone(0xFF155771, 0xFF0F2A40),
      const [0, 251, 43, 271, 57, 281, 89, 292, 120, 297, 141, 303, 174, 306],
      20,
      2.3,
    );
    layer(tone(0x68175776, 0x6D051D30), const [
      400,
      316,
      284,
      316,
      318,
      321,
      308,
      324,
      357,
      338,
      344,
      341,
      400,
      351,
    ]);
    shore(
      tone(0xFF10465E, 0xFF0D2738),
      const [400, 272, 380, 284, 371, 294, 340, 306, 315, 310, 281, 316],
      23,
      2.5,
    );
    shore(
      tone(0xFF0F4057, 0xFF0B2433),
      const [0, 298, 35, 303, 67, 321, 88, 325, 117, 340, 144, 344],
      34,
      3,
    );
    shore(
      tone(0xFF0A344D, 0xFF081E2D),
      const [400, 315, 368, 329, 357, 345, 297, 365],
      42,
      4,
    );

    final foreground = tone(0xFF08283C, 0xFF051625);
    final trees = Path();
    for (final (x, y, h) in const [
      (0.0, 378.0, 115.0),
      (19.0, 375.0, 142.0),
      (32.0, 380.0, 89.0),
      (49.0, 395.0, 122.0),
      (67.0, 397.0, 69.0),
      (87.0, 402.0, 97.0),
      (360.0, 401.0, 104.0),
      (380.0, 391.0, 133.0),
      (399.0, 390.0, 115.0),
    ]) {
      spruce(trees, x, y, h);
    }
    canvas.drawPath(trees, paint..color = foreground);
    shore(
      foreground,
      const [0, 342, 52, 356, 80, 375, 132, 386, 162, 400],
      53,
      4,
    );
    shore(foreground, const [400, 348, 361, 372, 331, 391, 300, 400], 43, 4);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FjordPainter oldDelegate) =>
      oldDelegate.dark != dark ||
      oldDelegate.sunrise != sunrise ||
      oldDelegate.hero != hero;
}
