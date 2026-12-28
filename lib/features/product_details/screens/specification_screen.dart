import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/widgets/leaflet.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_specification_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// All that the shop writes about a product, on the leaflet out of its box, with the product standing on the upper edge.
class SpecificationScreen extends StatelessWidget {
  const SpecificationScreen({super.key, required this.specification});

  final String specification;

  @override
  Widget build(BuildContext context) {
    final open = context.watch<ProductDetailsController>().productDetailsModel;
    final product = open?.details == specification ? open : null;
    final name = product?.name;

    return LavkooPage(
      title: getTranslated('product_specification', context) ?? '',
      slivers: [
        if (name != null)
          SliverToBoxAdapter(
            child: _Product(name, photo: product?.thumbnailFullUrl?.path),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
              LavkooPage.gutter, 0, LavkooPage.gutter, 40),
          sliver: SliverToBoxAdapter(
            child: Leaflet(child: SpecificationWords(specification)),
          ),
        ),
      ],
    );
  }
}

class _Product extends StatelessWidget {
  const _Product(this.name, {required this.photo});

  final String name;
  final String? photo;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(28, 4, 28, 0),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          LavkooNiche(
            width: 76,
            height: 92,
            child: CustomImageWidget(image: photo ?? ''),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: LavkooName(
                name,
                maxLines: 3,
                style: textBold.copyWith(
                    fontSize: 16,
                    height: 1.45,
                    color: LavkooLook.of(context).palette.text),
              ),
            ),
          ),
        ]),
      );
}
