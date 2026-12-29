import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/product_photo.dart';

/// The stage at the head of a product's page. Its photographs turn in one large niche that stands
/// on a plinth under the lamp; the small ones stand beside it, or dots under it, as the theme says.
///
/// While the page loads it holds the photo that travelled here, in the same place and at the same
/// size. The same key before and after keeps it the same gallery: the answer often comes while the
/// photo is still on its way to it.
class LavkooGallery extends StatefulWidget {
  const LavkooGallery({
    super.key,
    required this.look,
    required this.heroTag,
    required this.photos,
    this.arrivedAs,
    this.photoKey,
    this.current = 0,
    this.onTurn,
    this.onOpen,
    this.label,
    this.inTheNiche = const [],
    this.corner,
    this.glow,
    this.isGone = false,
    this.instead,
  });

  final LavkooLook look;
  final String heroTag;

  /// None while they are not known: bones lie in the niche then.
  final List<String> photos;

  /// The photo that travelled here, which stands until the first of [photos] is loaded: they are not
  /// always the same file.
  final String? arrivedAs;

  /// Marks the photo, for the picture that flies to the basket.
  final Key? photoKey;
  final int current;
  final ValueChanged<int>? onTurn;
  final VoidCallback? onOpen;
  final String? label;

  /// What lies on the photograph: a mark, a button that opens a preview.
  final List<Widget> inTheNiche;

  /// A round button in the corner that is cut out of the stage's floor for it.
  final Widget? corner;

  /// The colour of the shade that is chosen: the lamp throws a little of it on the floor.
  final Color? glow;

  /// Whether nothing is left of it. The lamp is turned down then.
  final bool isGone;

  /// What stands in the niche where no photograph will come.
  final Widget? instead;

  /// The room the page's own buttons take under the clock.
  static const double header = 58;

  /// What ties the photo at [index] to the same one over the whole screen.
  static String tagOf(String heroTag, int index) =>
      index == 0 ? heroTag : '$heroTag/$index';

  /// How high the stage is on this phone, with what lies under its clock.
  static double heightOf(BuildContext context,
          {required LavkooLook look, required int photos}) =>
      _Plan.of(context, look: look, photos: photos).stage.height;

  @override
  State<LavkooGallery> createState() => _LavkooGalleryState();
}

/// Where everything on the stage stands, measured from where the page begins to be read.
class _Plan {
  const _Plan._(
      {required this.stage, required this.niche, required this.thumbs});

  factory _Plan.of(BuildContext context,
      {required LavkooLook look, required int photos}) {
    final screen = MediaQuery.sizeOf(context);
    final top = MediaQuery.viewPaddingOf(context).top + LavkooGallery.header;
    final hasThumbs = photos > 1 && look.components.galleryHasThumbnails;
    final beside = hasThumbs ? _between + thumb.width + _edge : _start;
    final room = screen.width - _start - beside;
    final most =
        math.max(180.0, screen.height * _mostOfTheScreen - top - floor);
    final height = math.min(room * _tall, most);
    final width = math.min(room, height / _tall);

    return _Plan._(
      stage: Size(screen.width, top + height + floor),
      niche: Rect.fromLTWH(_start + (room - width) / 2, top, width, height),
      thumbs: hasThumbs ? 1 : 0,
    );
  }

  /// On the way from [from] to [to].
  factory _Plan.between(_Plan from, _Plan to, double way) => _Plan._(
        stage: Size.lerp(from.stage, to.stage, way)!,
        niche: Rect.lerp(from.niche, to.niche, way)!,
        thumbs: lerpDouble(from.thumbs, to.thumbs, way)!,
      );

  final Size stage;
  final Rect niche;

  /// How much there is of the photographs in small beside the niche.
  final double thumbs;

  @override
  bool operator ==(Object other) =>
      other is _Plan &&
      other.stage == stage &&
      other.niche == niche &&
      other.thumbs == thumbs;

  @override
  int get hashCode => Object.hash(stage, niche, thumbs);

  static const double _start = 24;
  static const double _between = 14;
  static const double _edge = 8;
  static const double _tall = 1.06;
  static const double _mostOfTheScreen = .62;

  /// Of the stage under the niche: the plinth, and the corner cut out for a button.
  static const double floor = 82;
  static const double notch = 72;
  static const Size thumb = Size(56, 66);
}

class _PlanTween extends Tween<_Plan> {
  _PlanTween({super.end});

  @override
  _Plan lerp(double t) => _Plan.between(begin!, end!, t);
}

class _LavkooGalleryState extends State<LavkooGallery> {
  late final PageController _pages =
      PageController(initialPage: widget.current);

  @override
  void didUpdateWidget(LavkooGallery old) {
    super.didUpdateWidget(old);
    if (old.current == widget.current || !_pages.hasClients) return;
    if (_pages.page?.round() != widget.current &&
        widget.current < widget.photos.length) {
      _turnTo(widget.current);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _turnTo(int index) {
    final motion = LavkooMotion.of(context);
    if (motion.moves(MotionFeature.gallery)) {
      _pages.animateToPage(index,
          duration: motion.duration, curve: motion.curve);
    } else {
      _pages.jumpToPage(index);
    }
  }

  /// While the page is on its way one photograph has the stage for itself. It moves over once the others are there.
  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);

    return TweenAnimationBuilder(
      tween: _PlanTween(
          end: _Plan.of(context,
              look: widget.look, photos: widget.photos.length)),
      duration:
          motion.moves(MotionFeature.gallery) ? motion.duration : Duration.zero,
      curve: motion.curve,
      builder: (context, plan, _) => _standing(plan),
    );
  }

  Widget _standing(_Plan plan) {
    final look = widget.look;
    final hasMany = widget.photos.length > 1;
    final corners = look.stageCorners.bottomLeft.y;

    return SizedBox.fromSize(
      size: plan.stage,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          // Its upper corners lie over the edge of the screen.
          top: -corners,
          left: 0,
          right: 0,
          bottom: 0,
          child: LavkooStage(
            outline: widget.corner == null
                ? RoundOutline(BorderRadius.circular(corners))
                : NotchOutline(
                    radius: corners,
                    at: AlignmentDirectional.bottomEnd,
                    button: _Plan.notch,
                    gap: 0),
            padding: EdgeInsets.only(top: corners),
            child: _Scenery(
              plan: plan,
              glow: widget.glow,
              isGone: widget.isGone,
              child: Stack(children: [
                PositionedDirectional(
                  start: plan.niche.left,
                  top: plan.niche.top,
                  width: plan.niche.width,
                  height: plan.niche.height,
                  child: _niche(),
                ),
                if (plan.thumbs > 0)
                  PositionedDirectional(
                    end: _Plan._edge,
                    top: plan.niche.top,
                    width: _Plan.thumb.width,
                    height: plan.niche.height - 12,
                    child: Opacity(
                        opacity: plan.thumbs.clamp(0, 1), child: _thumbs()),
                  )
                else if (hasMany)
                  PositionedDirectional(
                      start: 0, end: 0, bottom: 16, child: _dots()),
              ]),
            ),
          ),
        ),
        if (widget.corner case final corner?)
          PositionedDirectional(
            end: 0,
            bottom: 0,
            width: _Plan.notch,
            height: _Plan.notch,
            child: Center(child: corner),
          ),
      ]),
    );
  }

  Widget _niche() => Semantics(
        button: widget.onOpen != null,
        image: true,
        label: widget.label,
        child: LavkooWindow(
          key: widget.photoKey,
          outline: const NicheOutline(foot: 22),
          isDimmed: false,
          child: ColoredBox(
            color: widget.instead == null
                ? widget.look.palette.surfaceAlt
                : widget.look.night.garden.fill,
            child: Stack(fit: StackFit.expand, children: [
              if (widget.photos.isEmpty)
                widget.instead ??
                    const LavkooBone(outline: NicheOutline(foot: 22))
              else
                GestureDetector(
                  onTap: widget.onOpen,
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: widget.photos.length,
                    onPageChanged: widget.onTurn,
                    itemBuilder: (context, index) => _photo(index),
                  ),
                ),
              if (widget.instead == null)
                IgnorePointer(child: _LightOnThePhoto(isGone: widget.isGone)),
              ...widget.inTheNiche,
            ]),
          ),
        ),
      );

  /// A photograph wider than the niche is cut at its sides, and is sharp in what is left of it.
  static const double _wideOfTheScreen = 1.5;

  Widget _photo(int index) {
    // Decoded for the screen and not for the niche: the one that came along is then the very same picture where the niche grows narrower.
    final drawnWidth = MediaQuery.sizeOf(context).width * _wideOfTheScreen;
    Widget drawn(String image, {Widget? meanwhile}) => CustomImageWidget(
          image: image,
          drawnWidth: drawnWidth,
          fit: BoxFit.cover,
          meanwhile: meanwhile,
        );
    final arrived = index == 0 ? widget.arrivedAs ?? '' : '';

    return SharedPhoto(
      tag: LavkooGallery.tagOf(widget.heroTag, index),
      child: drawn(widget.photos[index],
          meanwhile: arrived.isEmpty ? null : drawn(arrived)),
    );
  }

  Widget _dots() {
    final garden = widget.look.night.garden;

    return ExcludeSemantics(
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var index = 0; index < widget.photos.length; index++)
          AnimatedContainer(
            duration: LavkooMotion.of(context).time(MotionFeature.gallery, .6),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: index == widget.current ? 22 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: index == widget.current ? garden.sand : garden.strongLine,
              borderRadius: BorderRadius.circular(9),
            ),
          ),
      ]),
    );
  }

  Widget _thumbs() {
    final photoWord = getTranslated('product_image', context) ?? '';

    return Center(
      child: ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: widget.photos.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) => LavkooPress(
          outline: const NicheOutline(foot: 12),
          label: '$photoWord ${index + 1}',
          isSelected: index == widget.current,
          onTap: () {
            LavkooTouch.selection();
            _turnTo(index);
          },
          child: LavkooNiche(
            width: _Plan.thumb.width,
            height: _Plan.thumb.height,
            isChosen: index == widget.current,
            child: CustomImageWidget(
                image: widget.photos[index],
                width: _Plan.thumb.width,
                height: _Plan.thumb.height,
                fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }
}

/// The lamp's light on the photograph: a breath of it above, and shade at its foot.
class _LightOnThePhoto extends StatelessWidget {
  const _LightOnThePhoto({required this.isGone});

  final bool isGone;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: LavkooMotion.of(context).duration,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isGone
                ? const [
                    Color(0x5203110B),
                    Color(0x5203110B),
                    Color(0x8F03110B),
                  ]
                : const [
                    Color(0x14FFE7BE),
                    Color(0x00000000),
                    Color(0x3303110B),
                  ],
            stops: const [0, .62, 1],
          ),
        ),
      );
}

/// What stands on the stage around the niche: its frame in the wall, the plinth, the light that
/// comes up once when the page is opened, and the colour the chosen shade throws on the floor.
class _Scenery extends StatelessWidget {
  const _Scenery(
      {required this.plan,
      required this.glow,
      required this.isGone,
      required this.child});

  final _Plan plan;
  final Color? glow;
  final bool isGone;
  final Widget child;

  static const double _low = .42;

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);
    final night = LavkooLook.of(context).night;
    final middle = plan.niche.center.dx / plan.stage.width;
    final none = night.garden.sand.withValues(alpha: 0);

    return Stack(fit: StackFit.expand, children: [
      TweenAnimationBuilder<Color?>(
        tween: ColorTween(begin: none, end: glow ?? none),
        duration: motion.duration * 1.5,
        curve: Curves.easeOut,
        builder: (context, colour, _) => CustomPaint(
          painter: _FloorPainter(
            plan.niche,
            look: night,
            direction: Directionality.of(context),
            glow: colour ?? none,
          ),
        ),
      ),
      TweenAnimationBuilder<double>(
        tween: Tween(begin: _low / 2, end: isGone ? _low : 1),
        duration: motion.time(MotionFeature.productImage, 2),
        curve: Curves.easeOut,
        builder: (context, strength, _) => LavkooStageLight(
          light: StageLight(
            at: middle,
            floor: (plan.niche.bottom + 8) / plan.stage.height,
            spread: math.min(1.3, plan.niche.width * 1.5 / plan.stage.width),
            strength: strength,
          ),
        ),
      ),
      child,
    ]);
  }
}

class _FloorPainter extends CustomPainter {
  const _FloorPainter(this.niche,
      {required this.look, required this.direction, required this.glow});

  final Rect niche;
  final LavkooLook look;
  final TextDirection direction;
  final Color glow;

  /// How far the frame in the wall stands off the photograph.
  static const double _frame = 9;
  static const double _over = 18;

  @override
  void paint(Canvas canvas, Size size) {
    final place = direction == TextDirection.ltr
        ? niche
        : Rect.fromLTWH(
            size.width - niche.right, niche.top, niche.width, niche.height);
    _paintFloor(canvas, size, place);
    _paintFrame(canvas, place);
    _paintGlow(canvas, place);
    _paintPlinth(canvas, place);
  }

  void _paintFloor(Canvas canvas, Size size, Rect place) {
    final floor = Rect.fromLTRB(0, place.bottom, size.width, size.height);
    canvas.drawRect(
        floor,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              look.garden.good.withValues(alpha: .15),
              look.garden.good.withValues(alpha: 0),
            ],
          ).createShader(floor));
  }

  void _paintFrame(Canvas canvas, Rect place) {
    final frame = Rect.fromLTRB(place.left - _frame, place.top - _frame,
        place.right + _frame, place.bottom);
    canvas.drawPath(
        const NicheOutline(foot: 0).pathOf(frame, direction),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(look.palette.surface, look.garden.good, .30)!,
              Color.lerp(look.palette.surface, look.garden.good, .10)!,
            ],
          ).createShader(frame));
    canvas.drawPath(
        const NicheOutline(foot: 0).pathOf(frame, direction),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              look.garden.edgeLit.withValues(alpha: .6),
              look.garden.edgeLit.withValues(alpha: .05),
            ],
          ).createShader(frame));
  }

  void _paintGlow(Canvas canvas, Rect place) {
    if (glow.a == 0) return;
    final pool = Rect.fromCenter(
        center: Offset(place.center.dx, place.bottom + 26),
        width: place.width * 1.5,
        height: 96);
    canvas.drawOval(
        pool,
        Paint()
          ..shader = RadialGradient(
            radius: .5,
            colors: [
              glow.withValues(alpha: .62 * glow.a),
              glow.withValues(alpha: .22 * glow.a),
              glow.withValues(alpha: 0),
            ],
            stops: const [0, .55, 1],
            transform: _Flattened(pool),
          ).createShader(pool));
  }

  void _paintPlinth(Canvas canvas, Rect place) {
    final top = Rect.fromCenter(
        center: Offset(place.center.dx, place.bottom - 1),
        width: place.width + _over * 2,
        height: 28);
    const deep = 16.0;
    final surface = look.palette.surfaceAlt;
    final side = Path()
      ..moveTo(top.left, top.center.dy)
      ..lineTo(top.left, top.center.dy + deep)
      ..arcToPoint(Offset(top.right, top.center.dy + deep),
          radius: Radius.elliptical(top.width / 2, top.height / 2),
          clockwise: false)
      ..lineTo(top.right, top.center.dy)
      ..close();
    canvas
      ..drawPath(
          side,
          Paint()
            ..shader = LinearGradient(colors: [
              Color.lerp(surface, look.palette.background, .55)!,
              Color.lerp(surface, look.garden.good, .14)!,
              Color.lerp(surface, look.palette.background, .6)!,
            ]).createShader(top))
      ..drawOval(
          top, Paint()..color = Color.lerp(surface, look.garden.good, .24)!)
      ..drawOval(
          top.deflate(.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = look.garden.edgeLit.withValues(alpha: .45));
  }

  @override
  bool shouldRepaint(_FloorPainter old) =>
      old.niche != niche ||
      old.look != look ||
      old.direction != direction ||
      old.glow != glow;
}

/// A round field of light laid flat on the floor.
class _Flattened extends GradientTransform {
  const _Flattened(this.pool);

  final Rect pool;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.identity()
        ..translateByDouble(pool.center.dx, pool.center.dy, 0, 1)
        ..scaleByDouble(pool.width / pool.shortestSide, 1, 1, 1)
        ..translateByDouble(-pool.center.dx, -pool.center.dy, 0, 1);
}
