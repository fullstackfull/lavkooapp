import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/product_photo.dart';

/// The photos of one product at the head of its page, with small ones to pick from or dots to count
/// by, as the theme says. While the page loads it holds the photo that travelled here, in the same
/// place and at the same size. The same key before and after keeps it the same gallery: the answer
/// often comes while the photo is still on its way to it.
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
    this.above = const [],
  });

  final LavkooLook look;
  final String heroTag;
  final List<String> photos;

  /// The photo that travelled here, which stands until the first of [photos] is loaded: they are not
  /// always the same file.
  final String? arrivedAs;

  /// Marks the first photo, for the picture that flies to the basket.
  final Key? photoKey;
  final int current;
  final ValueChanged<int>? onTurn;
  final VoidCallback? onOpen;
  final String? label;

  /// What lies on the photo: a badge, a preview button.
  final List<Widget> above;

  static const double _thumb = 60;

  @override
  State<LavkooGallery> createState() => _LavkooGalleryState();
}

class _LavkooGalleryState extends State<LavkooGallery> {
  late final PageController _pages =
      PageController(initialPage: widget.current);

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

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    final width = MediaQuery.sizeOf(context).width;
    final hasMany = widget.photos.length > 1;

    return Column(children: [
      SizedBox(
        height: width,
        child: LavkooWindow(
          outline: RoundOutline(BorderRadius.vertical(
              bottom: Radius.circular(look.shape.radiusCard + 6))),
          isDimmed: false,
          child: ColoredBox(
            color: look.palette.surfaceAlt,
            child: Stack(children: [
              Semantics(
                button: widget.onOpen != null,
                image: true,
                label: widget.label,
                child: GestureDetector(
                  onTap: widget.onOpen,
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: widget.photos.length,
                    onPageChanged: widget.onTurn,
                    itemBuilder: (context, index) {
                      final photo = CustomImageWidget(
                        image: widget.photos[index],
                        width: width,
                        height: width,
                        fit: BoxFit.contain,
                        meanwhile: index == 0 &&
                                (widget.arrivedAs?.isNotEmpty ?? false)
                            ? CustomImageWidget(
                                image: widget.arrivedAs!,
                                width: width,
                                height: width,
                                fit: BoxFit.contain,
                              )
                            : null,
                      );
                      return index == 0
                          ? KeyedSubtree(
                              key: widget.photoKey,
                              child: SharedPhoto(
                                  tag: widget.heroTag, child: photo))
                          : photo;
                    },
                  ),
                ),
              ),
              ...widget.above,
              if (hasMany && !look.components.galleryHasThumbnails)
                PositionedDirectional(
                    start: 0, end: 0, bottom: 14, child: _dots(context)),
            ]),
          ),
        ),
      ),
      if (hasMany && look.components.galleryHasThumbnails) _thumbs(context),
    ]);
  }

  Widget _dots(BuildContext context) => ExcludeSemantics(
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var index = 0; index < widget.photos.length; index++)
            AnimatedContainer(
              duration:
                  LavkooMotion.of(context).time(MotionFeature.gallery, .6),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: index == widget.current ? 20 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: index == widget.current
                    ? widget.look.palette.primary
                    : widget.look.palette.mutedText.withValues(alpha: .45),
                borderRadius: BorderRadius.circular(9),
              ),
            ),
        ]),
      );

  Widget _thumbs(BuildContext context) {
    final look = widget.look;
    final photoWord = getTranslated('product_image', context) ?? '';

    return SizedBox(
      height: LavkooGallery._thumb + 20,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        itemCount: widget.photos.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final isCurrent = index == widget.current;
          final corners =
              BorderRadius.circular((look.shape.radiusCard * .55).clamp(0, 16));

          return Semantics(
            button: true,
            selected: isCurrent,
            label: '$photoWord ${index + 1}',
            child: InkWell(
              borderRadius: corners,
              onTap: () => _turnTo(index),
              child: AnimatedContainer(
                duration:
                    LavkooMotion.of(context).time(MotionFeature.gallery, .6),
                width: LavkooGallery._thumb,
                foregroundDecoration: BoxDecoration(
                  borderRadius: corners,
                  border: Border.all(
                    color:
                        isCurrent ? look.palette.primary : look.palette.border,
                    width: isCurrent ? 2 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: corners,
                  child: ColoredBox(
                    color: look.palette.surfaceAlt,
                    child: CustomImageWidget(
                        image: widget.photos[index], fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
