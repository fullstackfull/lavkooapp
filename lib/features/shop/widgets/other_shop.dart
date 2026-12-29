import 'package:flutter/widgets.dart';
import 'package:syriapharmacy/features/shop/domain/models/more_store_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';

/// What stands on the door of [shop] while it is shut. Null for one that is open.
String? shutWordsOf(BuildContext context, MostPopularStoreModel shop) =>
    ShopHelper.shutWords(
      context,
      isClosed: shop.temporaryClose ?? false,
      isAway: ShopHelper.isVacationActive(context,
          startDate: shop.vacationStartDate,
          endDate: shop.vacationEndDate,
          vacationDurationType: shop.vacationDurationType,
          vacationStatus: shop.vacationStatus,
          isInHouseSeller: false),
      until: shop.vacationEndDate,
      vacationDurationType: shop.vacationDurationType,
      isInHouseSeller: false,
    );

/// Opens the page of [shop], which knows it by its seller. Without an [action] it only says where that page is.
String visitShop(MostPopularStoreModel shop,
        {RouteAction? action = RouteAction.push}) =>
    RouterHelper.getTopSellerRoute(
      action: action,
      slug: shop.slug,
      sellerId: shop.sellerId,
      temporaryClose: shop.temporaryClose ?? false,
      vacationStatus: shop.vacationStatus ?? false,
      vacationEndDate: shop.vacationEndDate,
      vacationStartDate: shop.vacationStartDate,
      vacationDurationType: shop.vacationDurationType,
      name: shop.name,
      banner: shop.bannerFullUrl?.path,
      image: shop.imageFullUrl?.path,
    );
