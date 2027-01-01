import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/brand/domain/models/brand_model.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart'
    show forwardChevron;
import 'package:syriapharmacy/features/pay_plans/widgets/later_under_a_price.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/widgets/choice_price.dart';
import 'package:syriapharmacy/features/wholesale/widgets/wholesale_prices.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Who makes it, what it is, what others gave it what it costs and what it may be paid in, in this order.
class ProductTitleWidget extends StatelessWidget {
  const ProductTitleWidget({super.key, required this.choice, this.onReviews});

  final ProductChoice choice;

  /// Leads to the reviews.
  final VoidCallback? onReviews;

  @override
  Widget build(BuildContext context) {
    final product = choice.product;
    final palette = LavkooLook.of(context).palette;
    final maker = context.watch<BrandController>().makerOf(product.brandId);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (maker?.name case final name? when name.isNotEmpty)
        _Maker(brand: maker!, name: name),
      Semantics(
        header: true,
        child: LavkooName(
          withoutMaker(product.name ?? '', maker?.name ?? ''),
          maxLines: 4,
          style: tajawalBlack.copyWith(
              fontSize: 26, height: 1.32, color: palette.text),
        ),
      ),
      _Taken(product: choice, onReviews: onReviews),
      const SizedBox(height: 10),
      ChoicePrice(choice: choice),
      WholesalePrices(choice: choice),
      LaterForAProduct(choice: choice),
    ]);
  }
}

/// The name of who makes it, which leads to all of theirs.
class _Maker extends StatelessWidget {
  const _Maker({required this.brand, required this.name});

  final BrandModel brand;
  final String name;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooPress(
      onTap: () => RouterHelper.getBrandCategoryRoute(
          action: RouteAction.push,
          isBrand: true,
          id: brand.id,
          name: name,
          image: brand.imageFullUrl?.path),
      outline: RoundOutline.all(10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: directionOf(name),
                style: textBold.copyWith(
                    fontSize: 15, color: look.garden.sandText)),
          ),
          const SizedBox(width: 2),
          Icon(forwardChevron(context), size: 20, color: look.garden.sandText),
        ]),
      ),
    );
  }
}

/// What customers gave it, and how many ordered it or keep it.
class _Taken extends StatelessWidget {
  const _Taken({required this.product, required this.onReviews});

  final ProductChoice product;
  final VoidCallback? onReviews;

  @override
  Widget build(BuildContext context) {
    final details = context.watch<ProductDetailsController>();
    final palette = LavkooLook.of(context).palette;
    final rating = double.tryParse(product.product.averageReview ?? '') ?? 0;
    final reviews = product.product.reviewsCount ?? 0;
    final counts = [
      if ((details.orderCount ?? 0) > 0)
        countedWords(context, details.orderCount!, 'orders'),
      if ((details.wishCount ?? 0) > 0)
        '${getTranslated('wish_listed', context)}: ${details.wishCount}',
    ];
    if (rating <= 0 && counts.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
          spacing: 16,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (rating > 0)
              LavkooPress(
                onTap: onReviews,
                outline: RoundOutline.all(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.star_rounded,
                        size: 21, color: LavkooLook.of(context).garden.sand),
                    const SizedBox(width: 5),
                    Text(rating.toStringAsFixed(1),
                        style: textBold.copyWith(
                            fontSize: 15.5, color: palette.text)),
                    const SizedBox(width: 8),
                    Text(countedWords(context, reviews, 'ratings'),
                        style: textMedium.copyWith(
                            fontSize: 14,
                            color: palette.mutedText,
                            decoration: TextDecoration.underline,
                            decorationColor:
                                LavkooLook.of(context).garden.strongLine)),
                  ]),
                ),
              ),
            for (final count in counts)
              Text(count,
                  style: textRegular.copyWith(
                      fontSize: 14, color: palette.mutedText)),
          ]),
    );
  }
}
