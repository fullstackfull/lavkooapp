import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/data/model/image_full_url.dart';
import 'package:syriapharmacy/helper/only_https.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/widgets/lavkoo_gallery.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Photographs over the whole screen, in the night, to be looked at from near: with two fingers, or
/// with two taps. Pulled down, they go back to the product.
class ProductImageScreen extends StatefulWidget {
  const ProductImageScreen(
      {super.key,
      required this.title,
      required this.imageList,
      this.heroTag,
      this.initial,
      this.onTurn});

  final String? title;
  final List<ImageFullUrl>? imageList;

  /// The gallery the photographs come from, and go back to.
  final String? heroTag;

  /// The one that is looked at first. Without it the one the page of the product shows.
  final int? initial;

  /// Tells the gallery which one it shall show meanwhile.
  final ValueChanged<int>? onTurn;

  @override
  State<ProductImageScreen> createState() => _ProductImageScreenState();
}

class _ProductImageScreenState extends State<ProductImageScreen> {
  late int _shown = widget.initial ??
      context.read<ProductDetailsController>().imageSliderIndex ??
      0;
  late final PageController _pages = PageController(initialPage: _shown);

  /// How far a finger has pulled the photograph down.
  double _pulled = 0;
  bool _isHeld = false;
  bool _isNear = false;

  static const double _farEnough = 120;
  static const double _fastEnough = 700;

  List<ImageFullUrl> get _photos => widget.imageList ?? const [];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _turned(int index) {
    setState(() => _shown = index);
    widget.onTurn?.call(index);
  }

  void _pull(DragUpdateDetails move) => setState(() {
        _isHeld = true;
        _pulled = math.max(0, _pulled + move.delta.dy);
      });

  void _letGo(DragEndDetails end) {
    if (_pulled > _farEnough || end.velocity.pixelsPerSecond.dy > _fastEnough) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _isHeld = false;
      _pulled = 0;
    });
  }

  void _show(int index) {
    final motion = LavkooMotion.of(context);
    _pages.animateToPage(index, duration: motion.duration, curve: motion.curve);
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light
            .copyWith(statusBarColor: Colors.transparent),
        child: LavkooNight(
          child: Builder(builder: (context) {
            final ground = LavkooLook.of(context).palette.background;

            return LavkooToTheEdge(
              color: ground,
              child: Scaffold(
                backgroundColor: ground,
                body: SafeArea(
                  child: Column(children: [
                    _head(context),
                    Expanded(child: _pulledDown(_gallery(context, ground))),
                    if (_photos.length > 1) _niches(context),
                  ]),
                ),
              ),
            );
          }),
        ),
      );

  Widget _head(BuildContext context) {
    final look = LavkooLook.of(context);
    final title = widget.title ?? '';

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(children: [
        LavkooRoundGlass(
            icon: Icons.close_rounded,
            label: MaterialLocalizations.of(context).closeButtonTooltip,
            onTap: () => Navigator.of(context).maybePop()),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textDirection: directionOf(title),
              textAlign: beginningOf(context),
              style: textBold.copyWith(
                  fontSize: 15.5, height: 1.35, color: look.palette.text)),
        ),
        const SizedBox(width: 12),
        if (_photos.length > 1)
          Text('${_shown + 1} / ${_photos.length}',
              textDirection: TextDirection.ltr,
              style: look.figure(17, color: look.palette.mutedText)),
        const SizedBox(width: 8),
      ]),
    );
  }

  /// From near, a finger moves the photograph about instead.
  Widget _pulledDown(Widget gallery) => GestureDetector(
        onVerticalDragUpdate: _isNear ? null : _pull,
        onVerticalDragEnd: _isNear ? null : _letGo,
        child: AnimatedContainer(
          duration: _isHeld ? Duration.zero : LavkooMotion.of(context).duration,
          curve: LavkooMotion.of(context).curve,
          transform: Matrix4.translationValues(0, _pulled, 0),
          child: gallery,
        ),
      );

  Widget _gallery(BuildContext context, Color ground) {
    final motion = LavkooMotion.of(context);
    final travels = widget.heroTag != null &&
        motion.sharedImages &&
        motion.moves(MotionFeature.productImage);

    return HeroMode(
      enabled: travels,
      child: PhotoViewGallery.builder(
        pageController: _pages,
        itemCount: _photos.length,
        onPageChanged: _turned,
        scaleStateChangedCallback: (state) =>
            setState(() => _isNear = state != PhotoViewScaleState.initial),
        backgroundDecoration: BoxDecoration(color: ground),
        loadingBuilder: (context, _) => Center(
            child: LavkooRings(
                width: 48, color: LavkooLook.of(context).night.garden.sand)),
        builder: (context, index) => _page(index),
      ),
    );
  }

  /// What stands where no photograph is, or where it did not come.
  static const Widget _emptyStage = CustomImageWidget(image: '');

  PhotoViewGalleryPageOptions _page(int index) {
    final path = _photos[index].path?.trim() ?? '';
    final travels = PhotoViewHeroAttributes(
        tag: LavkooGallery.tagOf(widget.heroTag ?? 'photo', index));

    return path.isEmpty
        ? PhotoViewGalleryPageOptions.customChild(
            disableGestures: true, heroAttributes: travels, child: _emptyStage)
        : PhotoViewGalleryPageOptions(
            imageProvider: CachedNetworkImageProvider(onlyHttps(path)),
            initialScale: PhotoViewComputedScale.contained,
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 3,
            errorBuilder: (_, __, ___) => _emptyStage,
            heroAttributes: travels,
          );
  }

  Widget _niches(BuildContext context) => SizedBox(
        height: 104,
        child: Center(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              for (final (index, photo) in _photos.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Semantics(
                    button: true,
                    selected: index == _shown,
                    label: '${index + 1}',
                    child: GestureDetector(
                      onTap: () => _show(index),
                      child: LavkooNiche(
                        width: 60,
                        height: 76,
                        isChosen: index == _shown,
                        child: CustomImageWidget(image: photo.path ?? ''),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );
}
