import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

class MinOrderQuantityWidget extends StatelessWidget {
  const MinOrderQuantityWidget({
    super.key,
    required this.minOrderQty,
    this.currentQty,
  });

  final int? minOrderQty;
  final int? currentQty;

  @override
  Widget build(BuildContext context) {
    final least = minOrderQty ?? 0;
    if (least <= 1 || (currentQty != null && currentQty! >= least)) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: LavkooStatus(
            '${getTranslated('minimum_order_quantity', context)} $least',
            tone: LavkooTone.waiting),
      ),
    );
  }
}
