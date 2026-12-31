import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/helper/only_https.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/phone_strength.dart';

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

  /// What stands in its place until it is loaded, instead of a quiet part of the page.
  final Widget? meanwhile;

  /// What stands in its place where there is none or it did not come, instead of an empty stage.
  final Widget? instead;
  const CustomImageWidget(
      {super.key,
        required this.image,
        this.height,
        this.width,
        this.drawnWidth,
        this.fit = BoxFit.cover,
        this.alignment = Alignment.center,
        this.meanwhile,
        this.instead});

  @override
  Widget build(BuildContext context) {
    // Guard: empty or whitespace-only URL causes CachedNetworkImage to crash
    // with "No host specified in URI file:///" — an empty stage stands there.
    final String url = image.trim();
    if (url.isEmpty) {
      return instead ?? _nothing();
    }
    final fade = LavkooMotion.of(context).duration * .6;
    return CachedNetworkImage(
      placeholder: (context, _) => meanwhile ?? _nothing(isOnItsWay: true),
      imageUrl: onlyHttps(url),
      fit: fit ?? BoxFit.cover,
      alignment: alignment,
      height: height,
      width: width,
      memCacheWidth: _decodedWidth(context),
      // What stood in its place goes out over it: were both half gone at once, the ground would shine through two photographs.
      fadeInDuration: meanwhile == null ? fade : Duration.zero,
      fadeOutDuration: fade,
      errorWidget: (context, _, __) => instead ?? _nothing(),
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
    final pixels = math.min(MediaQuery.devicePixelRatioOf(context),
        PhoneStrength.instance.forPictures.pixels);
    return math.max(1, (drawn * pixels).ceil());
  }

  /// The place of a photo is a quiet part of the page while the photo is on its way, and an empty stage
  /// where there is none: never a grey picture of a picture.
  Widget _nothing({bool isOnItsWay = false}) => SizedBox(
        height: height,
        width: width,
        child: isOnItsWay
            ? const LavkooBone(outline: RoundOutline(BorderRadius.zero))
            : const _EmptyStage(),
      );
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
