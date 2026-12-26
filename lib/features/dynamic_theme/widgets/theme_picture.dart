import 'dart:async';

import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/held_by_hand.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/while_in_sight.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/picture_framing.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// The picture of a section or of one thing in it, framed as its merchant asked and named for
/// whoever cannot see it.
class ThemePicture extends StatelessWidget {
  const ThemePicture({
    super.key,
    required this.settings,
    this.section,
    this.imageKey = 'image',
  });

  /// What carries the picture.
  final ThemeSettings settings;

  /// What says how it is framed where [settings] does not.
  final ThemeSettings? section;
  final String imageKey;

  @override
  Widget build(BuildContext context) {
    final look = ThemeStyle.of(context).look;
    final image =
        (imageKey == 'image' ? settings.string('image_mobile') : null) ??
            settings.string(imageKey);
    if (image == null) {
      return DecoratedBox(
          decoration: BoxDecoration(gradient: look.glow(look.palette.primary)));
    }

    final framing =
        PictureFraming.chosen([settings, if (section != null) section!]);
    final picture = ColoredBox(
      color: look.palette.surfaceAlt,
      child: framing.turn(
        context,
        CustomImageWidget(
          image: image,
          fit: framing.fit,
          alignment: framing.alignment,
          width: double.infinity,
          height: double.infinity,
        ),
      ),
    );
    final name = settings.string('image_alt');

    return name == null
        ? ExcludeSemantics(child: picture)
        : Semantics(image: true, label: name, child: picture);
  }
}

/// Several pictures in one place, each giving way to the next.
///
/// It stands still for a customer who asked their phone for less movement, and where nobody is
/// looking at the page it is on.
class PictureFrames extends StatefulWidget {
  const PictureFrames({
    super.key,
    required this.images,
    required this.time,
    required this.framing,
  });

  final List<String> images;
  final Duration time;
  final PictureFraming framing;

  @override
  State<PictureFrames> createState() => _PictureFramesState();
}

class _PictureFramesState extends State<PictureFrames> {
  Timer? _timer;
  int _frame = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isStill = LavkooMotion.of(context).duration == Duration.zero ||
        LavkooMotion.isReducedByDevice(context) ||
        HeldByHand.of(context) ||
        !TickerMode.valuesOf(context).enabled;
    if (isStill) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(widget.time, (_) => _next());
    }
  }

  void _next() {
    if (!mounted || !WhileInSight.of(context)) return;
    setState(() => _frame = (_frame + 1) % widget.images.length);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.framing.turn(
        context,
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 600),
          child: CustomImageWidget(
            key: ValueKey(_frame),
            image: widget.images[_frame % widget.images.length],
            fit: widget.framing.fit,
            alignment: widget.framing.alignment,
            width: double.infinity,
            height: double.infinity,
          ),
        ),
      );
}
