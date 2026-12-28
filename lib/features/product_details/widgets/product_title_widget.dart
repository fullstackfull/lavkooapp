import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_price.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/helper/color_helper.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What the product is: its name in full, what others gave it, what it costs, and the kinds it comes in.
class ProductTitleWidget extends StatelessWidget {
  final ProductDetailsModel? productModel;
  final String? averageRatting;

  /// Leads to the reviews.
  final VoidCallback? onReviews;

  /// Opens the choice of a kind, from the kinds that are named here.
  final VoidCallback? onChoose;

  const ProductTitleWidget(
      {super.key,
      required this.productModel,
      this.averageRatting,
      this.onReviews,
      this.onChoose});

  @override
  Widget build(BuildContext context) {
    final product = productModel;
    if (product == null) return const SizedBox.shrink();
    final palette = LavkooLook.of(context).palette;
    final rating = double.tryParse(averageRatting ?? '0') ?? 0;
    final reviews = product.reviewsCount ?? 0;
    final kinds = [
      for (final choice in product.choiceOptions ?? const [])
        if (choice.options?.isNotEmpty ?? false) choice,
    ];
    final colors = product.colors ?? const [];

    return Consumer<ProductDetailsController>(builder: (context, details, _) {
      final facts = [
        if ((details.orderCount ?? 0) > 0)
          (
            Icons.local_mall_outlined,
            countedWords(context, details.orderCount!, 'orders')
          ),
        if ((details.wishCount ?? 0) > 0)
          (
            Icons.favorite_border_rounded,
            '${details.wishCount} ${getTranslated('wish_listed', context)}'
          ),
      ];

      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Semantics(
              header: true,
              child: Text(product.name ?? '',
                  style: tajawalBlack.copyWith(
                      fontSize: 22, height: 1.4, color: palette.text)),
            ),
            if (rating > 0 || reviews > 0)
              InkWell(
                onTap: rating > 0 ? onReviews : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (rating > 0) ...[
                      Icon(Icons.star_rounded,
                          size: 20, color: BrandColors.star),
                      const SizedBox(width: 4),
                      Text(rating.toStringAsFixed(1),
                          style: tajawalHeavy.copyWith(
                              fontSize: 15, color: palette.text)),
                      const SizedBox(width: 8),
                    ],
                    if (reviews > 0) ...[
                      Flexible(
                        child: Text(countedWords(context, reviews, 'ratings'),
                            style: textMedium.copyWith(
                                fontSize: 14,
                                color: palette.mutedText,
                                decoration: rating > 0 && onReviews != null
                                    ? TextDecoration.underline
                                    : null,
                                decorationColor: palette.border)),
                      ),
                    ],
                  ]),
                ),
              ),
            const SizedBox(height: 6),
            ProductPrice(product: product),
            if (facts.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 18, runSpacing: 6, children: [
                for (final (icon, words) in facts)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(icon, size: 17, color: palette.mutedText),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(words,
                          style: textMedium.copyWith(
                              fontSize: 13, color: palette.mutedText)),
                    ),
                  ]),
              ]),
            ],
          ]),
        ),
        if (colors.isNotEmpty || kinds.isNotEmpty)
          LavkooPanel(
            onTap: onChoose,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (colors.isNotEmpty)
                    _Kind(
                      name: getTranslated('color', context) ?? '',
                      children: [
                        for (final color in colors)
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                                color: ColorHelper.hexCodeToColor(color.code),
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: palette.border, width: 1.5)),
                          ),
                      ],
                    ),
                  for (final (index, choice) in kinds.indexed) ...[
                    if (index > 0 || colors.isNotEmpty)
                      const SizedBox(height: 12),
                    _Kind(
                      name: '${choice.title ?? ''}'.toCapitalized(),
                      children: [
                        for (final option in choice.options!)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                                color: palette.surfaceAlt,
                                borderRadius:
                                    LavkooLook.of(context).innerCorners),
                            child: Text('$option'.trim(),
                                textDirection: directionOf('$option'),
                                style: textMedium.copyWith(
                                    fontSize: 14,
                                    height: 1.4,
                                    color: palette.text)),
                          ),
                      ],
                    ),
                  ],
                ]),
          ),
      ]);
    });
  }
}

/// One thing the product differs in, and what it can be.
class _Kind extends StatelessWidget {
  const _Kind({required this.name, required this.children});

  final String name;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name,
            style: textBold.copyWith(
                fontSize: 13.5,
                color: LavkooLook.of(context).palette.mutedText)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: children),
      ]);
}
