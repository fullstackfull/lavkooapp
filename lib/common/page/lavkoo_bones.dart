import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:syriapharmacy/helper/shops_answer.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// What is on its way, in the shape it will have. One light goes over all of its [LavkooBone]s
/// together, as the theme says and as the phone allows, and a screen reader hears of it once.
///
/// Bones inside of bones are lit by the outer ones.
class LavkooBones extends StatefulWidget {
  const LavkooBones({super.key, required this.child});

  final Widget child;

  static const Duration _round = Duration(milliseconds: 1700);

  @override
  State<LavkooBones> createState() => _LavkooBonesState();
}

class _LavkooBonesState extends State<LavkooBones>
    with SingleTickerProviderStateMixin {
  late final AnimationController _way =
      AnimationController(vsync: this, duration: LavkooBones._round);
  final GlobalKey _place = GlobalKey();
  bool _mayShine = false;

  @override
  void initState() {
    super.initState();
    ShopsAnswer.trouble.addListener(_shine);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _mayShine = _BoneLight.of(context) == null &&
        LavkooMotion.of(context).distance > 0 &&
        LavkooLook.of(context).components.loading != LookLoading.none;
    _shine();
  }

  /// Nothing is on its way where the shop does not answer.
  void _shine() {
    if (!_mayShine || ShopsAnswer.trouble.value != null) {
      _way.reset();
    } else if (!_way.isAnimating) {
      _way.repeat();
    }
  }

  @override
  void dispose() {
    ShopsAnswer.trouble.removeListener(_shine);
    _way.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _BoneLight.of(context) != null
      ? widget.child
      : Semantics(
          label:
              MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
          child: ExcludeSemantics(
            child: _BoneLight(
              way: _way,
              place: _place,
              child: KeyedSubtree(key: _place, child: widget.child),
            ),
          ),
        );
}

class _BoneLight extends InheritedWidget {
  const _BoneLight(
      {required this.way, required this.place, required super.child});

  final AnimationController way;
  final GlobalKey place;

  static _BoneLight? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_BoneLight>();

  @override
  bool updateShouldNotify(_BoneLight old) => old.way != way;
}

/// One part of what is on its way: a picture, a line of words, a button.
class LavkooBone extends StatelessWidget {
  const LavkooBone({super.key, this.width, this.height, this.outline});

  /// A line of words, [share] of the room wide.
  static Widget line(double height, {double share = 1}) => FractionallySizedBox(
        widthFactor: share,
        alignment: AlignmentDirectional.centerStart,
        child: LavkooBone(height: height),
      );

  /// As much as it is given where nothing is said.
  final double? width;
  final double? height;

  /// Round at its ends where nothing is said.
  final PaneOutline? outline;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final light = _BoneLight.of(context);
    final garden = look.garden;

    return SizedBox(
      width: width,
      height: height,
      child: _Bone(
        outline: outline ?? RoundOutline.all(((height ?? 20) / 2).clamp(0, 10)),
        way: light?.way,
        place: light?.place,
        isBreathing: look.components.loading == LookLoading.pulse,
        color: garden.strongFill,
        light: look.isDark ? const Color(0x33E3C294) : const Color(0xB3FFFFFF),
        direction: Directionality.of(context),
      ),
    );
  }
}

class _Bone extends LeafRenderObjectWidget {
  const _Bone({
    required this.outline,
    required this.way,
    required this.place,
    required this.isBreathing,
    required this.color,
    required this.light,
    required this.direction,
  });

  final PaneOutline outline;
  final AnimationController? way;
  final GlobalKey? place;
  final bool isBreathing;
  final Color color;
  final Color light;
  final TextDirection direction;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBone(this);

  @override
  void updateRenderObject(BuildContext context, _RenderBone renderObject) =>
      renderObject.bone = this;
}

class _RenderBone extends RenderBox {
  _RenderBone(this._bone);

  _Bone _bone;
  set bone(_Bone bone) {
    if (attached) _bone.way?.removeListener(markNeedsPaint);
    _bone = bone;
    if (attached) _bone.way?.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  /// How wide the band of light is, of all the bones together.
  static const double _band = .5;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _bone.way?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _bone.way?.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(Size(
          constraints.hasBoundedWidth ? constraints.maxWidth : 0,
          constraints.hasBoundedHeight ? constraints.maxHeight : 0));

  @override
  void paint(PaintingContext context, Offset offset) {
    final box = offset & size;
    final path = _bone.outline.pathOf(box, _bone.direction);
    context.canvas.drawPath(path, Paint()..color = _bone.color);

    final way = _bone.way;
    final whole = _bone.place?.currentContext?.findRenderObject();
    if (way == null || !way.isAnimating || whole is! RenderBox) return;
    if (_bone.isBreathing) {
      final breath = 1 - (way.value * 2 - 1).abs();
      context.canvas.drawPath(
          path,
          Paint()
            ..color = _bone.light.withValues(alpha: _bone.light.a * breath));
      return;
    }

    final from = localToGlobal(Offset.zero, ancestor: whole).dx;
    final isLeftwards = _bone.direction == TextDirection.rtl;
    final gone = isLeftwards ? 1 - way.value : way.value;
    final band = whole.size.width * _band;
    final left = offset.dx - from + (whole.size.width + band) * gone - band;
    if (left > box.right || left + band < box.left) return;
    context.canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(colors: [
          _bone.light.withValues(alpha: 0),
          _bone.light,
          _bone.light.withValues(alpha: 0),
        ]).createShader(Rect.fromLTWH(left, box.top, band, box.height)),
    );
  }
}
