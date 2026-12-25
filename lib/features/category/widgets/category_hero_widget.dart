import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/banner/controllers/banner_controller.dart';
import 'package:syriapharmacy/features/banner/domain/models/banner_model.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:provider/provider.dart';

/// The banner heading a category page, for whichever category the shopper is
/// standing on — a main category, a child or a sub-child alike.
///
/// The shop resolves which banner that is: the category's own, else the nearest
/// ancestor's, else none. Nothing is invented here — a category with no banner
/// anywhere above it renders nothing at all rather than stretching its little
/// round icon across the page.
class CategoryHeroWidget extends StatefulWidget {
  const CategoryHeroWidget({
    super.key,
    required this.categoryId,
    this.categoryName,
    this.initialImage,
  });

  final int? categoryId;
  final String? categoryName;

  /// A banner the caller already had — shown while this category's own header
  /// is still in flight, so opening a page never flashes an empty band.
  final String? initialImage;

  @override
  State<CategoryHeroWidget> createState() => _CategoryHeroWidgetState();
}

class _CategoryHeroWidgetState extends State<CategoryHeroWidget> {
  @override
  void initState() {
    super.initState();
    _request();
  }

  @override
  void didUpdateWidget(CategoryHeroWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The shopper switched sibling: the hero follows the selection.
    if (oldWidget.categoryId != widget.categoryId) _request();
  }

  void _request() {
    final int? id = widget.categoryId;
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<CategoryController>(context, listen: false)
          .getCategoryPageHeaderData(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CategoryController>(builder: (context, categoryProvider, _) {
      final String? resolved =
          categoryProvider.getBannerForCategory(widget.categoryId);
      final bool settled = categoryProvider.hasHeaderFor(widget.categoryId);

      // Until this category's own header answers, the caller's image stands in;
      // once it has answered, its verdict is final — including "no banner".
      final String? image = resolved ?? (settled ? null : widget.initialImage);
      if (image == null || image.trim().isEmpty || image == 'null') {
        return const SizedBox.shrink();
      }

      final BannerModel? hero =
          categoryProvider.getCategoryHero(widget.categoryId);

      final look = LavkooLook.of(context);
      final Widget banner = ClipRRect(
        borderRadius: look.cardCorners,
        child: Stack(children: [
          // As wide as the page and as high as the picture is: neither stretched nor cut.
          CustomImageWidget(
            image: image,
            width: double.infinity,
            fit: BoxFit.fitWidth,
            meanwhile: AspectRatio(
                aspectRatio: 2.2,
                child: ColoredBox(color: look.palette.surfaceAlt)),
          ),
          if (hero?.subTitle?.isNotEmpty ?? false)
            Positioned.directional(
              textDirection: Directionality.of(context),
              start: 0,
              end: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 26, 14, 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: .62),
                        Colors.black.withValues(alpha: 0),
                      ]),
                ),
                child: Text(hero!.subTitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textMedium.copyWith(
                        fontSize: 13, height: 1.5, color: Colors.white)),
              ),
            ),
        ]),
      );

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        // The hero carries the merchant's own action, resolved by the same
        // gateway every other banner in the app uses.
        child: hero == null
            ? banner
            : InkWell(
                borderRadius: look.cardCorners,
                onTap: () =>
                    Provider.of<BannerController>(context, listen: false)
                        .openBanner(context, hero),
                child: banner,
              ),
      );
    });
  }
}
