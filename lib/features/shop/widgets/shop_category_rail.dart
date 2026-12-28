import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// What this shop sells, as aisles the shopper can walk. An aisle narrows the list of the shop's products by the same question the sheet
/// asks, so the two never disagree about what a department means here.
class ShopCategoryRail extends StatelessWidget {
  const ShopCategoryRail({super.key, required this.isIn, required this.onWalk});

  /// Whether the list is of this department now.
  final bool Function(CategoryModel department) isIn;

  /// Into an aisle, or out of it again.
  final ValueChanged<CategoryModel> onWalk;

  @override
  Widget build(BuildContext context) {
    // The departments of this shop, never those of the whole marketplace, which this shop may not stock.
    final departments =
        context.watch<CategoryController>().sellerWiseCategoryList;
    if (departments.isEmpty) return const SizedBox.shrink();

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooHeading(getTranslated('shop_by_category', context)!),
      LavkooArchRow(
        count: departments.length,
        width: 88,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        arch: (index, width) => LavkooArch(
          name: departments[index].name ?? '',
          width: width,
          isChosen: isIn(departments[index]),
          picture: departments[index].displayImageUrl,
          onTap: () => onWalk(departments[index]),
        ),
      ),
    ]);
  }
}
