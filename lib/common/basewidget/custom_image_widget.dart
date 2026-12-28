import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/utill/images.dart';

class CustomImageWidget extends StatelessWidget {
  final String image;
  final double? height;
  final double? width;

  /// About how wide it is drawn, where neither [width] nor [height] says it: a picture is decoded no
  /// larger than it is seen.
  final double? drawnWidth;
  final BoxFit? fit;

  /// The part of the image that stays in sight where it is cut.
  final Alignment alignment;
  final String? placeholder;

  /// What stands in its place until it is loaded, instead of [placeholder].
  final Widget? meanwhile;

  /// What stands in its place where there is none or it did not come, instead of [placeholder].
  final Widget? instead;
  const CustomImageWidget(
      {super.key,
        required this.image,
        this.height,
        this.width,
        this.drawnWidth,
        this.fit = BoxFit.cover,
        this.alignment = Alignment.center,
        this.placeholder = Images.placeholder,
        this.meanwhile,
        this.instead});

  @override
  Widget build(BuildContext context) {
    // Guard: empty or whitespace-only URL causes CachedNetworkImage to crash
    // with "No host specified in URI file:///" — fall back to placeholder.
    final String url = image.trim();
    if (url.isEmpty) {
      return instead ?? _placeholder(context, fit ?? BoxFit.cover);
    }
    final fade = LavkooMotion.of(context).duration * .6;
    return CachedNetworkImage(
      placeholder: (context, _) =>
          meanwhile ?? _placeholder(context, BoxFit.cover, isOnItsWay: true),
      imageUrl: url,
      fit: fit ?? BoxFit.cover,
      alignment: alignment,
      height: height,
      width: width,
      memCacheWidth: _decodedWidth(context),
      // What stood in its place goes out over it: were both half gone at once, the ground would shine through two photographs.
      fadeInDuration: meanwhile == null ? fade : Duration.zero,
      fadeOutDuration: fade,
      errorWidget: (context, _, __) =>
          instead ?? _placeholder(context, BoxFit.cover),
    );
  }

  /// In pixels of the phone. A picture told by its height may be twice as wide as high, and still
  /// loses nothing.
  int _decodedWidth(BuildContext context) {
    final most = MediaQuery.sizeOf(context).longestSide;
    final told = [
      if (width case final width? when width.isFinite) width,
      if (height case final height? when height.isFinite) height * 2,
      if (drawnWidth case final drawn?) drawn,
    ];
    final drawn = told.isEmpty ? most : math.min(told.reduce(math.max), most);
    return math.max(
        1, (drawn * MediaQuery.devicePixelRatioOf(context)).ceil());
  }

  /// In a look the place of a photo is a quiet part of the page while the photo is on its way, and an
  /// empty stage where there is none: never a grey picture of a picture.
  Widget _placeholder(BuildContext context, BoxFit fit,
      {bool isOnItsWay = false}) {
    if ((placeholder ?? Images.placeholder) == Images.placeholder) {
      return SizedBox(
        height: height,
        width: width,
        child: isOnItsWay
            ? const LavkooBone(outline: RoundOutline(BorderRadius.zero))
            : const _EmptyStage(),
      );
    }
    return Image.asset(placeholder ?? Images.placeholder,
        height: height, width: width, fit: fit);
  }
}

/// A stage that is lit and has nothing on it.
class _EmptyStage extends StatelessWidget {
  const _EmptyStage();

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
            gradient: PaneDecoration.stageOf(LavkooLook.of(context))),
        child: const LavkooStageLight(light: StageLight(floor: .74)),
      );
}
