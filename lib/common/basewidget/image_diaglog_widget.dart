import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_pulled_away.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_hanging.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';

/// One picture alone on a wall at night, in a thin frame on two cords under a lamp. Two fingers, or two touches, bring the reader up to it;
/// a pull downwards or the button under it takes them away again.
class ImageDialog extends StatefulWidget {
  final String imageUrl;
  const ImageDialog({super.key, required this.imageUrl});

  static Future<void> open(BuildContext context, String picture) =>
      showDialog<void>(
        context: context,
        useSafeArea: false,
        builder: (_) => ImageDialog(imageUrl: picture),
      );

  @override
  State<ImageDialog> createState() => _ImageDialogState();
}

class _ImageDialogState extends State<ImageDialog>
    with SingleTickerProviderStateMixin {
  static const double _near = 2.5;
  static const double _nearest = 4;
  static const double _cords = 46;
  static const double _besideThePicture = 18;

  final TransformationController _stand = TransformationController();
  late final AnimationController _walk = AnimationController(vsync: this)
    ..addListener(() => _stand.value = _way!.evaluate(_walk));
  Matrix4Tween? _way;
  Offset _touched = Offset.zero;
  bool _isNear = false;

  @override
  void initState() {
    super.initState();
    _stand.addListener(() {
      final isNear = _stand.value.getMaxScaleOnAxis() > 1.02;
      if (isNear != _isNear) setState(() => _isNear = isNear);
    });
  }

  /// Up to the place that was touched, or back to where the whole picture is seen.
  void _goOrComeBack() {
    final there = Matrix4.identity();
    if (!_isNear) {
      there
        ..translateByDouble(
            _touched.dx * (1 - _near), _touched.dy * (1 - _near), 0, 1)
        ..scaleByDouble(_near, _near, 1, 1);
    }
    _way = Matrix4Tween(begin: _stand.value, end: there);
    _walk
      ..duration = LavkooMotion.of(context).duration
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _walk.dispose();
    _stand.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    void leave() => Navigator.of(context).pop();

    return LavkooPulledAway(
      isHeld: _isNear,
      onGone: leave,
      child: LavkooToTheEdge(
        color: PaneDecoration.stageOf(LavkooLook.of(context)).colors.last,
        child: Material(
          type: MaterialType.transparency,
          child: LavkooStage(
            outline: const ScreenOutline(),
            padding: EdgeInsets.zero,
            light: const StageLight(floor: .74, spread: .9),
            child: SafeArea(
              child: Stack(children: [
                Positioned.fill(
                  child: GestureDetector(
                    onDoubleTapDown: (hand) => _touched = hand.localPosition,
                    onDoubleTap: _goOrComeBack,
                    child: InteractiveViewer(
                      transformationController: _stand,
                      maxScale: _nearest,
                      panEnabled: _isNear,
                      clipBehavior: Clip.none,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                            _besideThePicture, 24, _besideThePicture, 84),
                        child: Center(child: _Hung(widget.imageUrl)),
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: LavkooNight(
                      child: LavkooRoundButton(
                          icon: Icons.close_rounded,
                          label: MaterialLocalizations.of(context)
                              .closeButtonTooltip,
                          onTap: leave),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Hung extends StatelessWidget {
  const _Hung(this.picture);

  final String picture;

  static const double _frame = 5;

  @override
  Widget build(BuildContext context) {
    final garden = LavkooLook.of(context).night.garden;
    final width = math.min(MediaQuery.sizeOf(context).width, 720.0);

    return LavkooHanging(
      child: CustomPaint(
        painter: CordsPainter(garden.sand,
            drop: _ImageDialogState._cords, from: .3, hasNails: true),
        child: Padding(
          padding: const EdgeInsets.only(top: _ImageDialogState._cords),
          child: Container(
            constraints: const BoxConstraints(minWidth: 140, minHeight: 140),
            padding: const EdgeInsets.all(_frame),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [garden.sandBright, garden.sand]),
              borderRadius: BorderRadius.circular(6),
              boxShadow: [
                BoxShadow(
                    color: garden.shade,
                    blurRadius: 34,
                    offset: const Offset(0, 18)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              // Sharp enough for whoever walks up to it.
              child: CustomImageWidget(
                  image: picture,
                  fit: BoxFit.contain,
                  drawnWidth: width * _ImageDialogState._near),
            ),
          ),
        ),
      ),
    );
  }
}
