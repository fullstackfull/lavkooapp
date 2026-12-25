import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/shop/domain/models/shop_navigation_model.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_heart.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:provider/provider.dart';

class FavouriteButtonWidget extends StatelessWidget {
  final Color backgroundColor;
  final Color? iconColor;
  final int? productId;
  final bool? fromProductDetails;
  final SellerNavigationModel? sellerNavigationModel;
  const FavouriteButtonWidget(
      {super.key,
      this.backgroundColor = Colors.black,
      this.iconColor,
      this.productId,
      this.fromProductDetails = false,
      this.sellerNavigationModel});
  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Consumer<AuthController>(builder: (context, authController, _) {
      bool isGuestMode = !authController.isLoggedIn();
      return Consumer<WishListController>(builder: (context, wishProvider, _) {
        bool isAdded = wishProvider.addedIntoWish.contains(productId);
        return GestureDetector(
          onTap: () {
            String? currentRouteName = ModalRoute.of(context)?.settings.name;
            final searchProvider =
                Provider.of<SearchProductController>(context, listen: false);

            if (isGuestMode) {
              if (searchProvider.searchFocusNode.hasFocus) {
                searchProvider.searchFocusNode.unfocus();
              }
              showModalBottomSheet(
                  backgroundColor: Colors.transparent,
                  context: context,
                  builder: (_) => NotLoggedInBottomSheetWidget(
                        fromFavoriteButton: true,
                        fromPage: currentRouteName,
                        onLoginSuccess: sellerNavigationModel?.sellerId == null
                            ? null
                            : () {
                                RouterHelper.getTopSellerRoute(
                                  action: RouteAction.pushReplacement,
                                  slug: sellerNavigationModel?.slug,
                                  sellerId: sellerNavigationModel?.sellerId,
                                  temporaryClose:
                                      sellerNavigationModel?.temporaryClose,
                                  vacationStatus:
                                      sellerNavigationModel?.vacationStatus,
                                  vacationEndDate:
                                      sellerNavigationModel?.vacationEndDate,
                                  vacationStartDate:
                                      sellerNavigationModel?.vacationStartDate,
                                  vacationDurationType: sellerNavigationModel
                                      ?.vacationDurationType,
                                  name: sellerNavigationModel?.name,
                                  banner: sellerNavigationModel?.banner,
                                  image: sellerNavigationModel?.image,
                                  fromMore: sellerNavigationModel?.fromMore,
                                  totalReview:
                                      sellerNavigationModel?.totalReview,
                                  totalProduct:
                                      sellerNavigationModel?.totalProduct,
                                );
                              },
                      ));
            } else {
              isAdded
                  ? wishProvider.removeWishList(
                      productId,
                    )
                  : wishProvider.addWishList(productId);
            }
          },
          child: LavkooHeart(
            look: look,
            isAdded: isAdded,
            isNew: wishProvider.justAdded == productId,
            isPlain: fromProductDetails ?? false,
          ),
        );
      });
    });
  }
}
