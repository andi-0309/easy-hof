import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'hof_glyph.dart';

const fjord = Color(0xFF102E43);
const sun = Color(0xFFFFAC65);

ThemeData nordicTheme(Brightness brightness, {bool wear = false}) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF086779),
        brightness: brightness,
      ).copyWith(
        primary: dark ? const Color(0xFF86D7E1) : const Color(0xFF086779),
        onPrimary: dark ? const Color(0xFF081928) : Colors.white,
        primaryContainer: dark
            ? const Color(0xFF1B4053)
            : const Color(0xFFDBEFF3),
        onPrimaryContainer: dark ? const Color(0xFFF3F8FC) : fjord,
        secondary: sun,
        onSecondary: fjord,
        surface: wear
            ? Colors.black
            : dark
            ? const Color(0xFF081928)
            : const Color(0xFFEDF6FA),
        onSurface: dark ? const Color(0xFFF3F8FC) : fjord,
        surfaceContainer: dark ? const Color(0xFF102B3E) : Colors.white,
        onSurfaceVariant: dark
            ? const Color(0xFFAEC9D8)
            : const Color(0xFF4B687B),
        outline: dark ? const Color(0xFFAEC9D8) : const Color(0xFF7794A5),
        error: dark ? const Color(0xFFFFB4AB) : const Color(0xFFB33B32),
      );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Inter',
  );
  final text = base.textTheme.apply(
    bodyColor: scheme.onSurface,
    displayColor: scheme.onSurface,
  );
  TextStyle heading(TextStyle? style, double size) => style!.copyWith(
    fontFamily: 'Manrope',
    fontWeight: FontWeight.w700,
    fontSize: size,
    letterSpacing: -size * .034,
    height: 1.25,
  );
  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: text.copyWith(
      headlineLarge: heading(text.headlineLarge, 32),
      headlineMedium: heading(text.headlineMedium, 26),
      titleLarge: heading(text.titleLarge, 20),
      titleMedium: heading(text.titleMedium, 17),
      bodyLarge: text.bodyLarge!.copyWith(height: 1.45, letterSpacing: 0),
      bodySmall: text.bodySmall!.copyWith(
        fontSize: wear ? 12 : 13,
        height: 1.4,
        letterSpacing: 0,
      ),
      bodyMedium: text.bodyMedium!.copyWith(
        fontSize: wear ? 14 : 16,
        height: 1.45,
        letterSpacing: 0,
      ),
    ),
    appBarTheme: AppBarTheme(
      systemOverlayStyle:
          (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
              .copyWith(statusBarColor: Colors.transparent),
      backgroundColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'Manrope',
        fontSize: 21,
        letterSpacing: -.85,
        fontWeight: FontWeight.w800,
        color: scheme.onSurface,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outline.withValues(alpha: .21),
      thickness: 1,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    cardTheme: CardThemeData(
      color: dark ? const Color(0xFF1B4053) : Colors.white,
      elevation: wear ? 1 : 2,
      shadowColor: fjord.withValues(alpha: .22),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: dark ? const Color(0xFF87A5B2) : const Color(0xFFDBEFF3),
          width: .7,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: _frameworkButtonStyle(scheme, wear),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: _frameworkButtonStyle(scheme, wear),
    ),
    textButtonTheme: TextButtonThemeData(
      style: _frameworkButtonStyle(scheme, wear),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: const Color(0xFF24677C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.onPrimary
            : scheme.onSurfaceVariant,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.primary
            : scheme.primaryContainer,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface.withValues(alpha: .85),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.all(12),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primary,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
    ),
  );
}

ButtonStyle _frameworkButtonStyle(ColorScheme scheme, bool wear) =>
    TextButton.styleFrom(
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
      disabledBackgroundColor: const Color(0xFFE1EBF0),
      disabledForegroundColor: const Color(0xFF397583),
      surfaceTintColor: Colors.transparent,
      shadowColor: const Color(0xFF24677C),
      elevation: 0,
      minimumSize: Size(40, wear ? 40 : 48),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outline.withValues(alpha: .15)),
      ),
      textStyle: const TextStyle(
        fontFamily: 'Inter',
        fontWeight: FontWeight.w700,
        fontSize: 15,
      ),
    );

/// Resolution-independent ridgelines appear behind every route, including Wear OS.
class NordicBackdrop extends StatelessWidget {
  const NordicBackdrop({
    super.key,
    required this.child,
    this.breath,
    this.oled = false,
    this.plain = false,
  });
  final bool plain;
  final bool oled;
  final ValueListenable<double>? breath;
  final Widget child;
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value:
        (Theme.of(context).brightness == Brightness.dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Theme.of(context).colorScheme.surface,
            ),
    child: ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Stack(
        children: [
          if (!plain)
            Positioned.fill(
              child: ExcludeSemantics(
                child: ValueListenableBuilder<double>(
                  valueListenable: breath ?? const AlwaysStoppedAnimation(0.0),
                  builder: (context, amount, _) =>
                      TweenAnimationBuilder<double>(
                        tween: Tween(
                          end: MediaQuery.disableAnimationsOf(context)
                              ? 0
                              : amount,
                        ),
                        duration: const Duration(milliseconds: 200),
                        builder: (context, value, _) => CustomPaint(
                          painter: MountainPainter(
                            dark:
                                Theme.of(context).brightness == Brightness.dark,
                            breath: value,
                            oled: oled,
                          ),
                        ),
                      ),
                ),
              ),
            ),
          child,
        ],
      ),
    ),
  );
}

/// A single scenic background: layered snowy ridges, foothills, trees and mist.
/// Coordinates are normalized so no bitmap or foreground illustration is needed.
class MountainPainter extends CustomPainter {
  const MountainPainter({
    required this.dark,
    this.breath = 0,
    this.oled = false,
  });
  final bool oled;
  final bool dark;
  final double breath;

  Path polygon(Size s, List<Offset> points) {
    final path = Path()
      ..moveTo(points.first.dx * s.width, points.first.dy * s.height);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx * s.width, p.dy * s.height);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final compact = w < 260;
    final band = Rect.fromLTWH(
      0,
      h - h * (compact ? .38 : .235),
      w,
      h * (compact ? .38 : .235),
    );
    final skyTop = oled
        ? Colors.black
        : dark
        ? const Color(0xFF081928)
        : const Color(0xFFEDF6FA);
    final skyBottom = oled
        ? Colors.black
        : dark
        ? const Color(0xFF081928)
        : const Color(0xFFF4F8FA);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [skyTop, skyBottom],
        ).createShader(Offset.zero & size),
    );
    canvas.save();
    canvas.translate(band.left, band.top);
    final s = band.size;
    final atmosphere = Rect.fromLTWH(0, -s.height * .4, w, s.height * 1.7);
    canvas.saveLayer(
      atmosphere,
      Paint()
        ..color = Colors.white.withValues(
          alpha: oled
              ? .20
              : dark
              ? .36
              : .32,
        ),
    );
    final sw = s.width, sh = s.height;
    final expansion = Curves.easeInOutSine.transform(breath.clamp(0.0, 1.0));
    // Every depth plane grows around the same bottom-center anchor. Peaks,
    // snow and facets share a transform, so the illustration stays coherent.
    void zoom(double amplitude) {
      canvas.translate(sw * .5, sh);
      canvas.scale(1 + expansion * amplitude);
      canvas.translate(-sw * .5, -sh);
    }

    final sunCenter = Offset(sw * .77, sh * .22 - expansion * 18);
    canvas.drawCircle(
      sunCenter,
      sw * .12,
      Paint()
        ..shader = RadialGradient(
          colors: dark
              ? [const Color(0xFFFFC477), const Color(0xFFFF9D42)]
              : [const Color(0xFFFFD49A), const Color(0xFFFFA04A)],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: sw * .12)),
    );
    canvas.save();
    zoom(.02);
    final distant = Path()
      ..moveTo(0, sh * .63)
      ..lineTo(sw * .15, sh * .35)
      ..lineTo(sw * .31, sh * .54)
      ..lineTo(sw * .54, sh * .22)
      ..lineTo(sw * .72, sh * .48)
      ..lineTo(sw * .90, sh * .30)
      ..lineTo(sw, sh * .47)
      ..lineTo(sw, sh)
      ..lineTo(0, sh)
      ..close();
    canvas.drawPath(
      distant,
      Paint()..color = dark ? const Color(0xFF417F92) : const Color(0xFFB9E0E8),
    );
    canvas.restore();
    canvas.save();
    zoom(.04);
    final peaks = [
      const [
        Offset(-.12, .65),
        Offset(.06, .34),
        Offset(.115, .29),
        Offset(.21, .055),
        Offset(.25, .18),
        Offset(.31, .26),
        Offset(.37, .43),
        Offset(.47, .61),
        Offset(.57, .82),
        Offset(-.12, .94),
      ],
      const [
        Offset(.42, .78),
        Offset(.55, .51),
        Offset(.67, .34),
        Offset(.735, .17),
        Offset(.805, .12),
        Offset(.88, .29),
        Offset(.96, .40),
        Offset(1.12, .71),
        Offset(1.12, .96),
      ],
    ];
    for (var i = 0; i < peaks.length; i++) {
      final mountain = polygon(s, peaks[i]);
      canvas.drawPath(
        mountain,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? [const Color(0xFF7FC7D5), const Color(0xFF33869A)]
                : [const Color(0xFF83C6D4), const Color(0xFF50A4B8)],
          ).createShader(Offset.zero & s),
      );
    }
    final snow = dark ? const Color(0xFFD9EDF0) : const Color(0xFFFFF8EE);
    canvas.drawPath(
      polygon(s, const [
        Offset(.21, .055),
        Offset(.25, .18),
        Offset(.31, .26),
        Offset(.37, .43),
        Offset(.29, .34),
        Offset(.263, .37),
        Offset(.22, .23),
        Offset(.20, .27),
        Offset(.17, .20),
        Offset(.19, .15),
      ]),
      Paint()..color = snow,
    );
    canvas.drawPath(
      polygon(s, const [
        Offset(.805, .12),
        Offset(.88, .29),
        Offset(.96, .40),
        Offset(.89, .35),
        Offset(.85, .38),
        Offset(.82, .29),
        Offset(.77, .32),
        Offset(.80, .21),
        Offset(.75, .25),
      ]),
      Paint()..color = snow,
    );
    final shadow = Paint()
      ..color = (dark ? const Color(0xFF136778) : const Color(0xFF2F91A6))
          .withValues(alpha: .55);
    for (final facet in [
      const [
        Offset(.21, .055),
        Offset(.19, .29),
        Offset(.08, .58),
        Offset(.25, .36),
        Offset(.20, .44),
        Offset(.31, .66),
        Offset(.18, .72),
      ],
      const [
        Offset(.805, .12),
        Offset(.81, .35),
        Offset(.70, .62),
        Offset(.88, .44),
        Offset(.79, .67),
        Offset(.96, .62),
      ],
      const [
        Offset(.115, .29),
        Offset(.06, .56),
        Offset(-.02, .63),
        Offset(.09, .50),
      ],
    ]) {
      canvas.drawPath(polygon(s, facet), shadow);
    }
    canvas.restore();
    for (var i = 0; i < 3; i++) {
      canvas.save();
      zoom(.045 + i * .01);
      final y = sh * (.49 + i * .15);
      final hills = Path()
        ..moveTo(-sw * .08, sh)
        ..lineTo(-sw * .08, y + sh * .13)
        ..cubicTo(
          sw * .12,
          y - sh * .12,
          sw * .18,
          y - sh * .06,
          sw * .35,
          y + sh * .08,
        )
        ..cubicTo(
          sw * .56,
          y + sh * .28,
          sw * .69,
          y - sh * .16,
          sw * 1.06,
          y + sh * .01,
        )
        ..lineTo(sw * 1.06, sh * 1.1)
        ..lineTo(-sw * .08, sh * 1.1)
        ..close();
      final colors = dark
          ? [
              const Color(0xFF358799),
              const Color(0xFF246E80),
              const Color(0xFF145465),
            ]
          : [
              const Color(0xFF75BBCB),
              const Color(0xFF4095A9),
              const Color(0xFF236F82),
            ];
      canvas.drawPath(
        hills,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colors[i], colors[i].withValues(alpha: .72)],
          ).createShader(Offset.zero & s),
      );
      canvas.restore();
    }
    canvas.save();
    zoom(.075);
    void tree(double x, double ground, double height) {
      final width = height * .43;
      final path = Path()
        ..moveTo(x, ground - height)
        ..lineTo(x - width * .38, ground - height * .55)
        ..lineTo(x - width * .16, ground - height * .58)
        ..lineTo(x - width * .58, ground - height * .26)
        ..lineTo(x - width * .27, ground - height * .29)
        ..lineTo(x - width * .72, ground - height * .05)
        ..lineTo(x - width * .07, ground - height * .10)
        ..lineTo(x - width * .07, ground)
        ..lineTo(x + width * .07, ground)
        ..lineTo(x + width * .07, ground - height * .10)
        ..lineTo(x + width * .72, ground - height * .05)
        ..lineTo(x + width * .27, ground - height * .29)
        ..lineTo(x + width * .58, ground - height * .26)
        ..lineTo(x + width * .16, ground - height * .58)
        ..lineTo(x + width * .38, ground - height * .55)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = dark ? const Color(0xFF0D485A) : const Color(0xFF1A6174),
      );
    }

    for (var i = 0; i < 34; i++) {
      final x = sw * i / 33;
      final edge = (x / sw - .5).abs() * 2;
      final ground = sh * (.97 - edge * .13);
      final height =
          sh *
          (.035 + math.pow(edge, 2) * (.12 + .06 * math.sin(i * 2.7).abs()));
      tree(x, ground, height);
    }
    tree(sw * .07, sh * .89, sh * .29);
    tree(sw * .115, sh * .91, sh * .23);
    tree(sw * .88, sh * .90, sh * .24);
    tree(sw * .94, sh * .88, sh * .31);
    canvas.restore();
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(MountainPainter old) =>
      old.dark != dark || old.breath != breath || old.oled != oled;
}

class NordicCard extends StatelessWidget {
  const NordicCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: Theme.of(context).colorScheme.surfaceContainer,
        border: Border.all(
          color: dark ? const Color(0xFF213E51) : const Color(0xADFFFFFF),
        ),
        boxShadow: [
          BoxShadow(
            color: (dark ? Colors.black : fjord).withValues(
              alpha: dark ? .15 : .065,
            ),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: fjord.withValues(alpha: .035),
            offset: const Offset(0, 2),
            blurRadius: 5,
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(26),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

enum NordicTone { sun, ice, petrol }

/// A quiet action for inline navigation, with a full-height touch target.
class NordicLink extends StatelessWidget {
  const NordicLink({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = onTap == null
        ? theme.disabledColor
        : theme.colorScheme.onSurface;
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  HofGlyph(icon, size: 20, color: color),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelLarge!.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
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

class NordicSymbol extends StatelessWidget {
  const NordicSymbol(this.icon, {super.key, this.warm = false, this.size = 46});
  final IconData icon;
  final bool warm;
  final double size;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: warm
            ? (dark ? const Color(0xFF50382B) : const Color(0xFFFFF0DC))
            : (dark ? const Color(0xFF1B4256) : const Color(0xFFE1F2F5)),
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: HofGlyph(
            icon,
            size: size * .56,
            color: warm
                ? (dark ? const Color(0xFFFFD693) : const Color(0xFFB35B16))
                : (dark ? const Color(0xFF8FE5EE) : const Color(0xFF006C80)),
          ),
        ),
      ),
    );
  }
}

class NordicRow extends StatelessWidget {
  const NordicRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.done = false,
    this.warm = false,
    this.trailing = Icons.chevron_right_rounded,
  });
  final String title, subtitle;
  final IconData icon, trailing;
  final bool done, warm;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Row(
              children: [
                if (MediaQuery.textScalerOf(context).scale(16) <= 21 ||
                    MediaQuery.sizeOf(context).width >= 440) ...[
                  NordicSymbol(done ? Icons.check_rounded : icon, warm: warm),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          title,
                          style: icon == Icons.air_rounded
                              ? theme.textTheme.titleLarge
                              : theme.textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall!.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  trailing,
                  size: trailing == Icons.chevron_right_rounded ? 24 : 20,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Numeric control shared by the two training setups.
class NordicStepper extends StatelessWidget {
  const NordicStepper({
    super.key,
    required this.label,
    required this.value,
    required this.minimum,
    required this.maximum,
    required this.onChanged,
    required this.language,
    this.step = 1,
    this.display,
  });
  final String label, language;
  final int value, minimum, maximum, step;
  final String? display;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    final de = language == 'de';
    final theme = Theme.of(context);
    final minus = NordicIconButton(
      tooltip: '$label ${de ? "verringern" : "– decrease"}',
      onPressed: value > minimum
          ? () => onChanged((value - step).clamp(minimum, maximum))
          : null,
      icon: const Icon(Icons.remove_rounded),
    );
    final plus = NordicIconButton(
      tooltip: '$label ${de ? "erhöhen" : "– increase"}',
      onPressed: value < maximum
          ? () => onChanged((value + step).clamp(minimum, maximum))
          : null,
      icon: const Icon(Icons.add_rounded),
    );
    final number = Text(
      display ?? '$value',
      textAlign: TextAlign.center,
      style: theme.textTheme.titleLarge!.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final compact =
            box.maxWidth < 268 ||
            MediaQuery.textScalerOf(context).scale(16) > 18;
        final title = Text(
          label,
          style: theme.textTheme.bodyMedium!.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        );
        final controls = Row(
          children: [
            minus,
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(fit: BoxFit.scaleDown, child: number),
              ),
            ),
            plus,
          ],
        );
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [title, const SizedBox(height: 6), controls],
                )
              : Row(
                  children: [
                    Expanded(child: title),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: display == null ? 156 : 178,
                      child: controls,
                    ),
                  ],
                ),
        );
      },
    );
  }
}

List<Color> nordicButtonColors(NordicTone tone, {bool disabled = false}) =>
    switch (tone) {
      NordicTone.sun =>
        disabled
            ? const [Color(0xFFFFE5CF), Color(0xFFFFCFAD)]
            : const [Color(0xFFFFBC78), Color(0xFFFF9955)],
      NordicTone.ice =>
        disabled
            ? const [Color(0xFFE9F1F4), Color(0xFFE1EBF0)]
            : const [Color(0xFFE8F3F7), Color(0xFFDFEFF5)],
      NordicTone.petrol =>
        disabled
            ? const [Color(0xFF7299A8), Color(0xFF597A8C)]
            : const [Color(0xFF116A7A), Color(0xFF0A485F)],
    };

/// Use a single opaque face. A transparent Material above it supplies ink
/// feedback without tinting the primary gradient.
class NordicButton extends StatefulWidget {
  const NordicButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.tone = NordicTone.ice,
    this.height = 56,
    this.fontSize = 16,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    this.radius = 24,
    this.minWidth = 48,
  }) : icon = null,
       label = null;
  const NordicButton.icon({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
    this.tone = NordicTone.ice,
    this.height = 56,
    this.fontSize = 16,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    this.radius = 24,
    this.minWidth = 48,
  }) : child = null;
  final VoidCallback? onPressed;
  final Widget? child, icon, label;
  final NordicTone tone;
  final double height, fontSize, radius, minWidth;
  final EdgeInsetsGeometry padding;
  @override
  State<NordicButton> createState() => _NordicButtonState();
}

class _NordicButtonState extends State<NordicButton> {
  bool down = false;
  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final scheme = Theme.of(context).colorScheme;
    final darkIce =
        scheme.brightness == Brightness.dark && widget.tone == NordicTone.ice;
    final foreground = widget.tone == NordicTone.petrol
        ? Colors.white
        : darkIce
        ? scheme.onSurface
        : fjord;
    final colors = darkIce
        ? (enabled
              ? const [Color(0xFF21465B), Color(0xFF193C50)]
              : const [Color(0xFF1D3444), Color(0xFF1B3344)])
        : nordicButtonColors(widget.tone, disabled: !enabled);
    final accent = widget.tone == NordicTone.sun;
    final shadow = accent ? const Color(0xFFC35C1E) : fjord;
    final radius = BorderRadius.circular(widget.radius);
    return Semantics(
      button: true,
      enabled: enabled,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: AnimatedContainer(
          duration: Duration(
            milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 135,
          ),
          curve: Curves.easeOutCubic,
          transformAlignment: Alignment.center,
          transform: Matrix4.diagonal3Values(
            down && enabled ? .977 : 1,
            down && enabled ? .977 : 1,
            1,
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
            border: Border.all(
              color: darkIce
                  ? const Color(0x1485D5E9)
                  : Colors.white.withValues(alpha: .24),
            ),
            boxShadow: [
              if (enabled && widget.tone != NordicTone.ice)
                BoxShadow(
                  color: shadow.withValues(
                    alpha: down
                        ? .03
                        : accent
                        ? .19
                        : .10,
                  ),
                  blurRadius: down ? 3 : 15,
                  offset: Offset(0, down ? 1 : 6),
                ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            shadowColor: Colors.transparent,
            elevation: 0,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onPressed,
              borderRadius: radius,
              splashColor: Colors.white.withValues(alpha: .2),
              highlightColor: Colors.white.withValues(alpha: .10),
              onHighlightChanged: enabled
                  ? (value) => setState(() => down = value)
                  : null,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: widget.minWidth,
                  minHeight: widget.height,
                ),
                child: Padding(
                  padding: widget.padding,
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: IconTheme.merge(
                      data: IconThemeData(
                        color: foreground.withValues(alpha: enabled ? 1 : .65),
                      ),
                      child: DefaultTextStyle.merge(
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: widget.fontSize,
                          letterSpacing: -.25,
                          fontWeight: FontWeight.w700,
                          color: foreground.withValues(
                            alpha: enabled ? 1 : .65,
                          ),
                        ),
                        child: widget.icon == null
                            ? widget.child!
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  widget.icon!,
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: DefaultTextStyle.merge(
                                      textAlign: TextAlign.center,
                                      child: widget.label!,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SunButton extends StatelessWidget {
  const SunButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon = Icons.play_arrow_rounded,
    this.secondary = false,
    this.large = false,
    this.deep = false,
    this.height,
  });
  final VoidCallback? onPressed;
  final String label;
  final IconData icon;
  final bool secondary, large, deep;
  final double? height;
  @override
  Widget build(BuildContext context) => NordicButton.icon(
    onPressed: onPressed,
    icon: Icon(icon),
    label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
    tone: deep
        ? NordicTone.petrol
        : secondary
        ? NordicTone.ice
        : NordicTone.sun,
    height: height ?? (large ? 76 : 56),
    fontSize: large ? 21 : 16,
    radius: 32,
  );
}

class NordicIconButton extends StatelessWidget {
  const NordicIconButton({
    super.key,
    required this.onPressed,
    required this.icon,
    this.tooltip,
    this.iconSize = 24,
    this.padding,
    this.constraints,
    this.visualDensity,
  });
  final VoidCallback? onPressed;
  final Widget icon;
  final String? tooltip;
  final double iconSize;
  final EdgeInsetsGeometry? padding;
  final BoxConstraints? constraints;
  final VisualDensity? visualDensity;
  @override
  Widget build(BuildContext context) {
    final small = visualDensity == VisualDensity.compact;
    final size = constraints?.minWidth ?? (small ? 40.0 : 48.0);
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final button = SizedBox.square(
      dimension: size,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: Center(
            child: Ink(
              width: size - 6,
              height: size - 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dark ? const Color(0xFF1A3548) : const Color(0xE6F9FCFD),
                border: Border.all(
                  color: scheme.outline.withValues(alpha: .18),
                ),
              ),
              child: Center(
                child: IconTheme.merge(
                  data: IconThemeData(
                    size: iconSize - 2,
                    color: onPressed == null
                        ? Theme.of(context).disabledColor
                        : scheme.onSurface,
                  ),
                  child: icon,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

class NordicSegmented<T> extends StatelessWidget {
  const NordicSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onSelectionChanged,
    this.showSelectedIcon = false,
  });
  final List<ButtonSegment<T>> segments;
  final Set<T> selected;
  final ValueChanged<Set<T>>? onSelectionChanged;
  final bool showSelectedIcon;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final duration = Duration(
      milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 210,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF091F30) : const Color(0xFFEDF4F7),
        borderRadius: BorderRadius.circular(19),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            for (final segment in segments)
              Expanded(
                child: Builder(
                  builder: (context) {
                    final active = selected.contains(segment.value);
                    final enabled =
                        onSelectionChanged != null && segment.enabled;
                    return Semantics(
                      selected: active,
                      button: true,
                      enabled: enabled,
                      child: AnimatedContainer(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          color: active ? scheme.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [
                            if (active)
                              BoxShadow(
                                color: scheme.primary.withValues(alpha: .15),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                          ],
                        ),
                        child: Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(15),
                            onTap: enabled
                                ? () => onSelectionChanged!({segment.value})
                                : null,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 8,
                                ),
                                child: Center(
                                  child: AnimatedDefaultTextStyle(
                                    duration: duration,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge!
                                        .copyWith(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -.2,
                                          color: !enabled
                                              ? Theme.of(context).disabledColor
                                              : active
                                              ? scheme.onPrimary
                                              : scheme.onSurfaceVariant,
                                        ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child:
                                          segment.label ??
                                          Text('${segment.value}'),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class NordicDropdown<T> extends StatelessWidget {
  const NordicDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.isExpanded = true,
    this.height = 56,
  });
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final bool isExpanded;
  final double height;
  @override
  Widget build(BuildContext context) => NordicButton(
    onPressed: onChanged == null
        ? null
        : () async {
            final choice = await showDialog<T>(
              context: context,
              builder: (context) => SimpleDialog(
                insetPadding: const EdgeInsets.all(12),
                contentPadding: const EdgeInsets.all(12),
                children: [
                  for (final item in items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: NordicButton(
                        tone: item.value == value
                            ? NordicTone.petrol
                            : NordicTone.ice,
                        onPressed: !item.enabled
                            ? null
                            : () => Navigator.pop(context, item.value),
                        child: item.child,
                      ),
                    ),
                ],
              ),
            );
            if (choice != null) onChanged?.call(choice);
          },
    height: height,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: items.firstWhere((item) => item.value == value).child),
        const SizedBox(width: 8),
        const Icon(Icons.expand_more_rounded),
      ],
    ),
  );
}

class NordicNavigationBar extends StatelessWidget {
  const NordicNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
  });
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<NavigationDestination> destinations;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final duration = Duration(
      milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 240,
    );
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: nordicPageWidth),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                color: dark ? const Color(0xFF102B3E) : Colors.white,
                border: Border.all(
                  color: dark
                      ? const Color(0xFF244356)
                      : const Color(0xBFE1EDF3),
                ),
                boxShadow: [
                  BoxShadow(
                    color: (dark ? Colors.black : fjord).withValues(
                      alpha: dark ? .24 : .095,
                    ),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: AnimatedAlign(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        alignment: AlignmentDirectional(
                          destinations.length < 2
                              ? 0
                              : -1 +
                                    2 *
                                        selectedIndex /
                                        (destinations.length - 1),
                          0,
                        ),
                        child: FractionallySizedBox(
                          widthFactor: 1 / destinations.length,
                          heightFactor: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(26),
                              color: dark
                                  ? const Color(0xFF20475A)
                                  : const Color(0xFFE0F2F4),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < destinations.length; i++)
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final selected = i == selectedIndex;
                                final color = selected
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant;
                                return Semantics(
                                  button: true,
                                  selected: selected,
                                  child: Material(
                                    type: MaterialType.transparency,
                                    child: InkWell(
                                      onTap: () => onDestinationSelected(i),
                                      borderRadius: BorderRadius.circular(26),
                                      child: SizedBox(
                                        height: 58,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 4,
                                          ),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              IconTheme.merge(
                                                data: IconThemeData(
                                                  size: 23,
                                                  color: color,
                                                ),
                                                child: destinations[i].icon,
                                              ),
                                              const SizedBox(height: 3),
                                              Flexible(
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Text(
                                                    destinations[i].label,
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      height: 1.2,
                                                      letterSpacing: -.1,
                                                      color: color,
                                                      fontWeight: selected
                                                          ? FontWeight.w700
                                                          : FontWeight.w500,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shared phone grid for headers, route content and fixed actions.
const nordicPageWidth = 560.0;
const nordicPageInset = 24.0;

class NordicAppBar extends StatelessWidget implements PreferredSizeWidget {
  const NordicAppBar({
    super.key,
    required this.title,
    this.actions,
    this.automaticallyImplyLeading = true,
    this.toolbarHeight = 56,
  });
  final Widget title;
  final List<Widget>? actions;
  final bool automaticallyImplyLeading;
  final double toolbarHeight;
  @override
  Size get preferredSize => Size.fromHeight(toolbarHeight);
  @override
  Widget build(BuildContext context) {
    final back = automaticallyImplyLeading && Navigator.canPop(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: nordicPageWidth),
        child: AppBar(
          toolbarHeight: toolbarHeight,
          automaticallyImplyLeading: false,
          titleSpacing: back ? 12 : nordicPageInset,
          title: title,
          leadingWidth: back ? 72 : null,
          leading: back
              ? Padding(
                  padding: const EdgeInsets.only(left: nordicPageInset),
                  child: Center(
                    child: NordicIconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                  ),
                )
              : null,
          actionsPadding: const EdgeInsets.only(right: nordicPageInset),
          actions: actions,
        ),
      ),
    );
  }
}
