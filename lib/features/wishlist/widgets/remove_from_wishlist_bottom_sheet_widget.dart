import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Asks before a product is taken from what the customer keeps, and shows which one it is.
class RemoveFromWishlistBottomSheet extends StatelessWidget {
  const RemoveFromWishlistBottomSheet(
      {super.key, required this.productId, this.name, this.photo});

  final int? productId;
  final String? name;
  final String? photo;

  @override
  Widget build(BuildContext context) => LavkooConfirm(
        photo: photo,
        title: getTranslated('remove_from_wish', context) ?? '',
        note: name,
        confirm: getTranslated('remove', context) ?? '',
        isDanger: true,
        onConfirm: () {
          context.read<WishListController>().removeWishList(productId);
          Navigator.of(context).pop();
        },
      );
}
