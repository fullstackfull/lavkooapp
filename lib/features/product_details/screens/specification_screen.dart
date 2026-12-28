import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_specification_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// All that the shop writes about a product, to be read like a page of a book: on the ground, with
/// air on both sides.
class SpecificationScreen extends StatelessWidget {
  const SpecificationScreen({super.key, required this.specification});

  final String specification;

  @override
  Widget build(BuildContext context) => LavkooPage(
        title: getTranslated('product_specification', context) ?? '',
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
            sliver:
                SliverToBoxAdapter(child: SpecificationWords(specification)),
          ),
        ],
      );
}
