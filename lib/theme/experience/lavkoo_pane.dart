import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';

/// What a surface of the garden is.
enum PaneKind {
  /// The ordinary one: the ground shines through it a little.
  pane,

  /// The same where nothing may shine through, as over a picture.
  solid,

  /// A plate let into a pane: no edge, no shade.
  inset,

  /// Night in both lights. The one that leads a screen, see [LavkooStage].
  stage,

  /// A lamp itself. Once to a screen and no more.
  lamp,
}

/// A surface of the garden: its fall of light, an upper edge lit by the lamp above, and the shade
/// it throws on the ground.
class LavkooPane extends StatelessWidget {
  const LavkooPane({
    super.key,
    required this.child,
    this.kind = PaneKind.pane,
    this.outline,
    this.padding = const EdgeInsets.all(18),
    this.margin = EdgeInsets.zero,
    this.isUnderLamp = false,
    this.notch,
    this.onTap,
    this.label,
  });

  final Widget child;
  final PaneKind kind;

  /// The theme's own card where nothing is said.
  final PaneOutline? outline;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  /// Whether it stands near the top of a page, where the lamp of the ceiling is.
  final bool isUnderLamp;

  /// A round button, 48 wide, in a corner that is cut out of the pane for it.
  final Widget? notch;
  final VoidCallback? onTap;

  /// What a screen reader calls it where it can be pressed and its own words are not enough.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final shape = outline ??
        (notch == null
            ? RoundOutline(look.cardCorners)
            : NotchOutline(radius: look.shape.radiusCard));
    final surface = DecoratedBox(
      decoration: PaneDecoration.of(look,
          kind: kind, outline: shape, isUnderLamp: isUnderLamp),
      child: Padding(
        padding: padding,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: PaneDecoration.inkOf(look, kind)),
          child: child,
        ),
      ),
    );
    final pressed = onTap == null
        ? surface
        : LavkooPress(
            onTap: onTap, outline: shape, label: label, child: surface);

    return Padding(
      padding: margin,
      child: notch == null
          ? pressed
          : Stack(fit: StackFit.passthrough, children: [
              pressed,
              PositionedDirectional(
                top: 0,
                end: 0,
                width: 48,
                height: 48,
                child: notch!,
              ),
            ]),
    );
  }
}

/// The light a lamp throws round itself: a lit button, the chosen place of a bar.
List<BoxShadow> lampShade(LavkooLook look, {double strength = 1}) =>
    look.shape.shadow == 0
        ? const []
        : [
            BoxShadow(
              color: look.garden.lampGlow
                  .withValues(alpha: look.garden.lampGlow.a * strength),
              offset: const Offset(0, 9),
              blurRadius: 22,
              spreadRadius: -8,
            ),
          ];

/// How a surface of the garden is painted, for a widget that has its own box to paint.
@immutable
class PaneDecoration extends Decoration {
  const PaneDecoration({
    required this.outline,
    required this.fill,
    this.edge = const Color(0x00000000),
    this.line = const Color(0x00000000),
    this.lineWidth = 1,
    this.shade = const [],
    this.isShadeUnderneath = false,
  });

  factory PaneDecoration.of(
    LavkooLook look, {
    PaneKind kind = PaneKind.pane,
    PaneOutline? outline,
    bool isUnderLamp = false,
  }) {
    final garden = look.garden;
    final shape = outline ?? RoundOutline(look.cardCorners);
    final width = look.shape.borderWidth;
    final edge = isUnderLamp ? garden.edgeLit : garden.edge;

    return switch (kind) {
      PaneKind.pane => PaneDecoration(
          outline: shape,
          fill: _downwards(garden.pane, const [0, .52, 1]),
          edge: edge,
          line: garden.line,
          lineWidth: width,
          shade: paneShade(look),
        ),
      PaneKind.solid => PaneDecoration(
          outline: shape,
          fill: _downwards([garden.paneOver, look.palette.surface]),
          edge: edge,
          line: garden.line,
          lineWidth: width,
          shade: paneShade(look),
          isShadeUnderneath: true,
        ),
      PaneKind.inset => PaneDecoration(
          outline: shape,
          fill: _downwards([garden.fill, garden.fill]),
          lineWidth: 0,
        ),
      PaneKind.stage => PaneDecoration(
          outline: shape,
          fill: stageOf(look),
          edge: look.night.garden.edgeLit.withValues(alpha: .42),
          line: look.night.garden.line,
          lineWidth: width,
          shade: paneShade(look),
          isShadeUnderneath: true,
        ),
      PaneKind.lamp => PaneDecoration(
          outline: shape,
          fill: garden.lampCard,
          edge: const Color(0xE6FFFAEE),
          line: const Color(0x00FFFFFF),
          lineWidth: width,
          shade: [
            BoxShadow(
              color: garden.lampCard.colors.last.withValues(alpha: .42),
              offset: const Offset(0, 18),
              blurRadius: 40,
              spreadRadius: -22,
            ),
          ],
          isShadeUnderneath: true,
        ),
    };
  }

  /// The colour words are written in on a surface of [kind].
  static Color inkOf(LavkooLook look, PaneKind kind) => switch (kind) {
        PaneKind.stage => look.night.palette.text,
        PaneKind.lamp => look.garden.lampCardInk,
        _ => look.palette.text,
      };

  /// The night behind a leading stage, from its lit head to its foot.
  static LinearGradient stageOf(LavkooLook look) {
    final night = look.night;
    return _downwards([
      Color.lerp(night.palette.surface, night.garden.good, .13)!,
      Color.lerp(night.palette.surface, night.palette.background, .35)!,
    ]);
  }

  /// The shade a pane throws, as deep as the theme's shadows are: a pool under it, never a grey rim.
  static List<BoxShadow> paneShade(LavkooLook look) {
    final depth = (look.shape.shadow / .4).clamp(0.0, 1.6);
    return depth == 0
        ? const []
        : [
            BoxShadow(
              color: look.garden.shade
                  .withValues(alpha: (look.garden.shade.a * depth).clamp(0, 1)),
              offset: const Offset(0, 32),
              blurRadius: 40,
              spreadRadius: -30,
            ),
          ];
  }

  static LinearGradient _downwards(List<Color> colors, [List<double>? stops]) =>
      LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
        stops: stops,
      );

  final PaneOutline outline;
  final Gradient fill;

  /// The line round it, from its lit upper edge down.
  final Color edge;
  final Color line;
  final double lineWidth;
  final List<BoxShadow> shade;

  /// Whether the shade may lie behind the surface too, which only hides it where it is solid.
  final bool isShadeUnderneath;

  @override
  Path getClipPath(Rect rect, TextDirection textDirection) =>
      outline.pathOf(rect, textDirection);

  @override
  bool hitTest(Size size, Offset position, {TextDirection? textDirection}) =>
      outline
          .pathOf(Offset.zero & size, textDirection ?? TextDirection.ltr)
          .contains(position);

  @override
  PaneDecoration? lerpFrom(Decoration? a, double t) =>
      a is PaneDecoration ? _between(a, this, t) : null;

  @override
  PaneDecoration? lerpTo(Decoration? b, double t) =>
      b is PaneDecoration ? _between(this, b, t) : null;

  static PaneDecoration _between(
          PaneDecoration a, PaneDecoration b, double t) =>
      PaneDecoration(
        outline: t < .5 ? a.outline : b.outline,
        fill: Gradient.lerp(a.fill, b.fill, t)!,
        edge: Color.lerp(a.edge, b.edge, t)!,
        line: Color.lerp(a.line, b.line, t)!,
        lineWidth: a.lineWidth + (b.lineWidth - a.lineWidth) * t,
        shade: BoxShadow.lerpList(a.shade, b.shade, t)!,
        isShadeUnderneath: t < .5 ? a.isShadeUnderneath : b.isShadeUnderneath,
      );

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _PanePainter(this);

  @override
  bool operator ==(Object other) =>
      other is PaneDecoration &&
      other.outline == outline &&
      other.fill == fill &&
      other.edge == edge &&
      other.line == line &&
      other.lineWidth == lineWidth &&
      other.isShadeUnderneath == isShadeUnderneath &&
      _isSameShade(other.shade, shade);

  static bool _isSameShade(List<BoxShadow> one, List<BoxShadow> other) =>
      one.length == other.length &&
      [for (final (at, shadow) in one.indexed) shadow == other[at]]
          .every((isSame) => isSame);

  @override
  int get hashCode => Object.hash(outline, fill, edge, line, lineWidth,
      isShadeUnderneath, Object.hashAll(shade));
}

class _PanePainter extends BoxPainter {
  _PanePainter(this.pane);

  final PaneDecoration pane;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final box = offset & configuration.size!;
    final direction = configuration.textDirection ?? TextDirection.ltr;
    final round = pane.outline.roundOf(box, direction);
    void draw(Paint paint, {double inset = 0}) {
      if (round != null) {
        canvas.drawRRect(round.deflate(inset), paint);
      } else {
        canvas.drawPath(
            pane.outline.pathOf(box.deflate(inset), direction), paint);
      }
    }

    _paintShade(canvas, box, round, direction);
    draw(Paint()..shader = pane.fill.createShader(box));
    if (pane.lineWidth == 0 || pane.edge.a == 0 && pane.line.a == 0) return;
    draw(
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = pane.lineWidth
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [pane.edge, pane.line, pane.line],
          stops: [0, (46 / box.height).clamp(.12, .8), 1],
        ).createShader(box),
      inset: pane.lineWidth / 2,
    );
  }

  void _paintShade(
      Canvas canvas, Rect box, RRect? round, TextDirection direction) {
    if (pane.shade.isEmpty) return;
    canvas.save();
    // A pane is a little transparent: its own shade would lie behind it like dirt.
    if (!pane.isShadeUnderneath) {
      canvas.clipRect(Rect.fromLTRB(
          box.left - 60, box.bottom - 10, box.right + 60, box.bottom + 90));
    }
    for (final shadow in pane.shade) {
      final paint = shadow.toPaint();
      final cast = box.shift(shadow.offset).inflate(shadow.spreadRadius);
      if (cast.width <= 0 || cast.height <= 0) continue;
      if (round != null) {
        canvas.drawRRect(pane.outline.roundOf(cast, direction)!, paint);
      } else {
        canvas.drawRRect(
            RRect.fromRectAndRadius(cast, const Radius.circular(20)), paint);
      }
    }
    canvas.restore();
  }
}
