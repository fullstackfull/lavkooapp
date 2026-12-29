import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/glass_budget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// A slab of clear, lit acrylic: the page shows through it softened, light falls across its face
/// and catches its bevelled edge, and it throws one soft shadow.
///
/// For the few things that float over a page -- the header, the bottom bar, the bar a product is
/// bought from, a panel on the hero -- and never for something there is one of per product.
class LavkooGlass extends StatefulWidget {
  const LavkooGlass({
    super.key,
    required this.look,
    required this.place,
    required this.child,
    this.corners,
    this.strength = 1,
  });

  final LavkooLook look;
  final GlassPlace place;
  final Widget child;

  /// The slab's corners; the theme's own radius where they are not given.
  final BorderRadius? corners;

  /// How much of the slab is there: 0 is bare page, for a header that gathers as the page scrolls.
  final double strength;

  /// The brightness a page keeps behind a dark slab, so pale words stay readable over a white photo.
  static const double darkPaneBrightness = .48;

  @override
  State<LavkooGlass> createState() => _LavkooGlassState();
}

class _LavkooGlassState extends State<LavkooGlass> {
  GlassBudget get _budget => GlassBudget.instance;

  bool get _isGlass =>
      widget.look.glass.isGlass(widget.place) && !_isRefusedByDevice;

  bool _isRefusedByDevice = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isRefusedByDevice = MediaQuery.highContrastOf(context) ||
        MediaQuery.invertColorsOf(context);
    _askForBlur();
  }

  @override
  void didUpdateWidget(LavkooGlass old) {
    super.didUpdateWidget(old);
    _askForBlur();
  }

  /// Only a slab that can be seen counts: a covered route mutes its tickers, and a tab that is not
  /// the current one is invisible.
  void _askForBlur() {
    final isSeen = TickerMode.valuesOf(context).enabled &&
        Visibility.of(context) &&
        widget.strength > 0;
    isSeen && _isGlass ? _budget.show(this) : _budget.hide(this);
  }

  @override
  void dispose() {
    _budget.hide(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _budget,
        builder: (context, child) {
          final glass = widget.look.glass;
          final corners = widget.corners ?? BorderRadius.circular(glass.radius);
          final isLive =
              _isGlass && _budget.isLive(this, most: glass.maxLiveLayers);

          return DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: corners,
              boxShadow: widget.look.softShadow(glass.shadow * widget.strength),
            ),
            child: ClipRRect(
              borderRadius: corners,
              child: BackdropFilter(
                enabled: isLive && widget.strength > 0,
                filter: _frost(glass.blur, isDark: widget.look.isDark),
                child: CustomPaint(
                  painter: GlassPainter(
                    corners: corners,
                    body: _body(isLive: isLive),
                    light: _isGlass
                        ? glass.reflection *
                            widget.strength *
                            (widget.look.isDark ? .3 : 1)
                        : 0,
                    edge: glass.borderOpacity * widget.strength,
                    line: widget.look.palette.border,
                    isDark: widget.look.isDark,
                  ),
                  child: child,
                ),
              ),
            ),
          );
        },
        child: RepaintBoundary(child: widget.child),
      );

  /// The colour of the slab itself.
  Color _body({required bool isLive}) {
    final palette = widget.look.palette;
    final glass = widget.look.glass;
    if (!_isGlass) return palette.surface.withValues(alpha: widget.strength);

    final tinted =
        Color.lerp(palette.surface, palette.glassTint, glass.tintStrength)!;
    // Without blur the page behind is sharp, and only a milkier slab keeps words readable on it.
    // Under a bar the page's own words run by: they must not be read through it.
    // The bar a product is bought from carries its price, so the page barely shows through it.
    final isABar = widget.place != GlassPlace.hero;
    final opacity = isLive
        ? (widget.place == GlassPlace.buyBar
            ? glass.opacity.clamp(.88, 1.0)
            : glass.opacity)
        : glass.opacity.clamp(
            switch ((glass.fallbackIsTranslucent, isABar)) {
              (true, false) => .88,
              (true, true) || (false, false) => .96,
              (false, true) => 1.0,
            },
            1.0);

    return tinted.withValues(alpha: opacity * widget.strength);
  }

  static ui.ImageFilter _frost(double blur, {required bool isDark}) {
    final softened = ui.ImageFilter.blur(
        sigmaX: blur, sigmaY: blur, tileMode: TileMode.mirror);
    if (!isDark) return softened;

    const kept = LavkooGlass.darkPaneBrightness;
    return ui.ImageFilter.compose(
      outer: const ColorFilter.matrix(<double>[
        kept, 0, 0, 0, 0, //
        0, kept, 0, 0, 0, //
        0, 0, kept, 0, 0, //
        0, 0, 0, 1, 0, //
      ]),
      inner: softened,
    );
  }
}

/// The face and the edge of a slab. The light comes from the top left whatever the direction of the
/// page is read in: it is a lamp in the room, not a word.
@visibleForTesting
class GlassPainter extends CustomPainter {
  const GlassPainter({
    required this.corners,
    required this.body,
    required this.light,
    required this.edge,
    required this.line,
    required this.isDark,
  });

  final BorderRadius corners;
  final Color body;
  final double light;
  final double edge;
  final Color line;
  final bool isDark;

  static Color _white(double alpha) =>
      Colors.white.withValues(alpha: alpha.clamp(0, 1));

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final box = Offset.zero & size;
    final slab = corners.toRRect(box);

    canvas.drawRRect(slab, Paint()..color = body);

    if (light > 0) {
      canvas.drawRRect(
        slab,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const [0, .32, .68, 1],
            colors: [
              _white(.5 * light),
              _white(.08 * light),
              _white(0),
              _white(.18 * light),
            ],
          ).createShader(box),
      );
    }

    if (edge > 0) {
      canvas
        ..drawRRect(
          slab.deflate(.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = line.withValues(alpha: (isDark ? .9 : .7) * edge),
        )
        ..drawRRect(
          slab.deflate(1.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: const [0, .3, .7, 1],
              colors: [
                _white((isDark ? .38 : .95) * edge),
                _white(.22 * edge),
                _white(.1 * edge),
                _white((isDark ? .26 : .75) * edge),
              ],
            ).createShader(box),
        );
    }
  }

  @override
  bool shouldRepaint(GlassPainter old) =>
      old.corners != corners ||
      old.body != body ||
      old.light != light ||
      old.edge != edge ||
      old.line != line ||
      old.isDark != isDark;
}
