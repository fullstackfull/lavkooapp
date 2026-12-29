import 'package:syriapharmacy/features/shop/domain/models/shop_again_from_recent_store_model.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';

/// Something a customer bought, and the shop it came from: the platform's own or that of one of its sellers.
extension BoughtThere on ShopAgainFromRecentStoreModel {
  bool get _isFromTheHouse => isAddedByAdmin ?? false;

  String shopName(ConfigModel? config) =>
      (_isFromTheHouse ? config?.inHouseShop?.name : seller?.shop?.name) ?? '';

  String shopMark(ConfigModel? config) =>
      (_isFromTheHouse
          ? config?.inHouseShop?.imageFullUrl?.path
          : seller?.shop?.imageFullUrl?.path) ??
      '';

  void visitAgain(ConfigModel? config) {
    if (_isFromTheHouse) {
      final holiday = config?.inhouseVacationAdd;
      RouterHelper.getTopSellerRoute(
          action: RouteAction.push,
          sellerId: 0,
          fromMore: true,
          slug: config?.inHouseShop?.slug,
          temporaryClose: config?.inhouseTemporaryClose?.status ?? false,
          vacationStatus: holiday?.status,
          vacationEndDate: holiday?.vacationEndDate,
          vacationStartDate: holiday?.vacationStartDate,
          vacationDurationType: holiday?.vacationDurationType,
          name: config?.inHouseShop?.name,
          banner: config?.inHouseShop?.bannerFullUrl?.path,
          image: config?.inHouseShop?.imageFullUrl?.path);
      return;
    }
    final shop = seller?.shop;
    RouterHelper.getTopSellerRoute(
        action: RouteAction.push,
        slug: shop?.slug,
        sellerId: seller?.id,
        temporaryClose: shop?.temporaryClose ?? false,
        vacationStatus: shop?.vacationStatus,
        vacationDurationType: shop?.vacationDurationType,
        name: shop?.name,
        banner: shop?.bannerFullUrl?.path,
        image: shop?.imageFullUrl?.path);
  }
}
