import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:provider/provider.dart';

class RemoveFromWishlistBottomSheet extends StatelessWidget {
  final int? productId;
  final int? index;
  const RemoveFromWishlistBottomSheet(
      {super.key, required this.productId, required this.index});

  void _confirm(BuildContext context) {
    Provider.of<WishListController>(context, listen: false)
        .removeWishList(productId, index: index);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return LavkooConfirm(
      picture: Image.asset(Images.removeWish),
      title: getTranslated('remove_from_wish', context)!,
      note: getTranslated('remove_this_item', context),
      confirm: getTranslated('remove', context)!,
      isDanger: true,
      onConfirm: () => _confirm(context),
    );
  }
}
