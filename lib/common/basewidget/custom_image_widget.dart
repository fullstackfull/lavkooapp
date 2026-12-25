import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/images.dart';

class CustomImageWidget extends StatelessWidget {
  final String image;
  final double? height;
  final double? width;
  final BoxFit? fit;

  /// The part of the image that stays in sight where it is cut.
  final Alignment alignment;
  final String? placeholder;

  /// What stands in its place until it is loaded, instead of [placeholder].
  final Widget? meanwhile;
  const CustomImageWidget(
      {super.key,
        required this.image,
        this.height,
        this.width,
        this.fit = BoxFit.cover,
        this.alignment = Alignment.center,
        this.placeholder = Images.placeholder,
        this.meanwhile});

  @override
  Widget build(BuildContext context) {
    // Guard: empty or whitespace-only URL causes CachedNetworkImage to crash
    // with "No host specified in URI file:///" — fall back to placeholder.
    final String url = image.trim();
    if (url.isEmpty) {
      return _placeholder(context, fit ?? BoxFit.cover);
    }
    return CachedNetworkImage(
      placeholder: (context, _) =>
          meanwhile ?? _placeholder(context, BoxFit.cover),
      imageUrl: url,
      fit: fit ?? BoxFit.cover,
      alignment: alignment,
      height: height,
      width: width,
      errorWidget: (context, _, __) => _placeholder(context, BoxFit.cover),
    );
  }

  /// In a look the place of a photo that is not there is the look's own quiet ground, and not a grey
  /// picture of a picture.
  Widget _placeholder(BuildContext context, BoxFit fit) {
    final look = LavkooLook.maybeOf(context);
    if (look != null && (placeholder ?? Images.placeholder) == Images.placeholder) {
      return Container(
        height: height,
        width: width,
        color: look.palette.surfaceAlt,
        alignment: Alignment.center,
        child: Icon(Icons.image_outlined,
            size: 22, color: look.palette.mutedText.withValues(alpha: .5)),
      );
    }
    return Image.asset(placeholder ?? Images.placeholder,
        height: height, width: width, fit: fit);
  }
}
