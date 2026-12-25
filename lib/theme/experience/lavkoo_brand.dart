import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// The approved mark, green on a pale ground and ivory on a dark one, never any other colour and
/// never turned round for a page read from the right. The shop's own logo takes its place where the
/// theme sets one.
class LavkooBrand extends StatelessWidget {
  const LavkooBrand({
    super.key,
    required this.height,
    required this.onDark,
    this.isMonogram = false,
  });

  /// The height of the drawing itself, without the clear space around it.
  final double height;
  final bool onDark;
  final bool isMonogram;

  /// The guideline keeps half the height of the O clear on every side, and the O is as tall as the
  /// drawing.
  static const double clearSpace = .5;

  static const Size _logo = Size(726.61, 234.61);
  static const Size _monogram = Size(300.84, 154.80);

  static String assetFor({required bool onDark, bool isMonogram = false}) =>
      'assets/svg/lavkoo-${isMonogram ? 'monogram' : 'logo'}'
      '-${onDark ? 'ivory' : 'green'}.svg';

  @override
  Widget build(BuildContext context) {
    final set = context.select<DynamicThemeController?, Object?>((theme) =>
        theme?.tokens.branding['mobile_logo'] ??
        theme?.tokens.branding['logo']);
    final drawn = isMonogram ? _monogram : _logo;
    final approved = SvgPicture.asset(
      assetFor(onDark: onDark, isMonogram: isMonogram),
      height: height,
      width: height * drawn.aspectRatio,
      matchTextDirection: false,
    );

    return Semantics(
      image: true,
      label: 'LAVKOO',
      excludeSemantics: true,
      child: isMonogram || set is! String || !set.startsWith('http')
          ? approved
          : CachedNetworkImage(
              imageUrl: set,
              height: height,
              fit: BoxFit.contain,
              placeholder: (_, __) => approved,
              errorWidget: (_, __, ___) => approved,
            ),
    );
  }
}

/// The logo at the head of a page: the approved one on a page that wears a look, in the colour its
/// ground asks for, and [classic] on any other.
class LavkooPageLogo extends StatelessWidget {
  const LavkooPageLogo({super.key, required this.classic, this.height = 56});

  final Widget classic;
  final double height;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.maybeOf(context);
    if (look == null) return classic;

    return Padding(
      padding: EdgeInsets.all(height * LavkooBrand.clearSpace),
      child: Center(
          heightFactor: 1,
          child: LavkooBrand(height: height, onDark: look.isDark)),
    );
  }
}
