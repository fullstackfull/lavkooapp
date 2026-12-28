import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/chat/domain/models/chat_model.dart';
import 'package:syriapharmacy/features/shop/widgets/seller_card.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// One talk: who with, what was said last and when. What has not been read yet is told by a light and its count.
class ChatItemWidget extends StatelessWidget {
  const ChatItemWidget({
    super.key,
    required this.chat,
    required this.isShop,
    required this.onRead,
  });

  final Chat chat;

  /// Whether it is with a shop, and not with who brings the orders.
  final bool isShop;
  final VoidCallback onRead;

  bool get _isOwnShop => isShop && chat.adminId == 0;

  /// Null once the account was deleted.
  String? _name(BuildContext context) {
    final name = !isShop
        ? '${chat.deliveryMan?.fName ?? ''} ${chat.deliveryMan?.lName ?? ''}'
        : chat.sellerInfo != null && chat.adminId == null
            ? chat.sellerInfo?.shops?.first.name
            : _isOwnShop
                ? context
                    .read<SplashController>()
                    .configModel
                    ?.inHouseShop
                    ?.name
                : null;
    return (name ?? '').trim().isEmpty ? null : name!.trim();
  }

  String _picture(BuildContext context) =>
      (!isShop
          ? chat.deliveryMan?.imageFullUrl?.path
          : _isOwnShop
              ? context
                  .read<SplashController>()
                  .configModel
                  ?.inHouseShop
                  ?.imageFullUrl
                  ?.path
              : chat.sellerInfo?.shops?.first.imageFullUrl?.path) ??
      '';

  bool _isClosedForNow(BuildContext context) => !isShop
      ? false
      : _isOwnShop
          ? context
                  .read<SplashController>()
                  .configModel
                  ?.inhouseTemporaryClose
                  ?.status ??
              false
          : chat.sellerInfo?.shops?.first.temporaryClose ?? false;

  bool _isOnHoliday(BuildContext context) {
    if (!isShop) return false;
    if (_isOwnShop) {
      final holiday =
          context.read<SplashController>().configModel?.inhouseVacationAdd;
      return (holiday?.status ?? false) &&
          ShopHelper.isVacationActive(context,
              startDate: holiday?.vacationStartDate,
              endDate: holiday?.vacationEndDate,
              vacationDurationType: holiday?.vacationDurationType,
              vacationStatus: holiday?.status,
              isInHouseSeller: true);
    }
    final shop = chat.sellerInfo?.shops?.first;
    return shop?.vacationEndDate != null &&
        ShopHelper.isVacationActive(context,
            startDate: DateTime.parse(shop!.vacationStartDate!),
            endDate: DateTime.parse(shop.vacationEndDate!),
            vacationDurationType: shop.vacationDurationType,
            vacationStatus: shop.vacationStatus,
            isInHouseSeller: false);
  }

  void _open(BuildContext context) {
    final int? id = isShop ? chat.sellerId ?? chat.adminId : chat.deliveryManId;
    final name = _name(context);
    context.read<ChatController>().seenMessage(context, id, id);
    if (name == null && chat.adminId == null) {
      showCustomSnackBarWidget(
          getTranslated('user_account_was_deleted', context), context,
          snackBarType: SnackBarType.error);
      return;
    }
    onRead();
    RouterHelper.getChatScreenRoute(
      action: RouteAction.push,
      id: id,
      name: name ?? '',
      image: _picture(context),
      isDelivery: !isShop,
      phone:
          isShop ? '' : '${chat.deliveryMan?.code}${chat.deliveryMan?.phone}',
      isShopOnVacation: _isOnHoliday(context),
      isShopTemporaryClosed: _isClosedForNow(context),
      userType: isShop ? 1 : 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final name = _name(context) ?? getTranslated('shop_not_found', context)!;
    final unseen = chat.unseenMessageCount ?? 0;
    final isShut = _isClosedForNow(context);
    final isAway = isShut || _isOnHoliday(context);
    final said = chat.message ?? getTranslated('sent_attachment', context)!;

    return LavkooPress(
      onTap: () => _open(context),
      outline: RoundOutline(look.innerCorners),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(children: [
          if (isShop)
            ShopFace(
                size: 62,
                name: name,
                picture: _picture(context),
                isShut: isAway)
          else
            LavkooMedal(
                size: 58,
                isChosen: unseen > 0,
                child: _picture(context).isEmpty
                    ? Center(
                        child: Text(name.characters.first,
                            style: tajawalBlack.copyWith(
                                fontSize: 23, color: look.garden.sandText)))
                    : CustomImageWidget(
                        image: _picture(context), width: 58, height: 58)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: directionOf(name),
                        textAlign: beginningOf(context),
                        style: tajawalHeavy.copyWith(
                            fontSize: 16, height: 1.4, color: palette.text)),
                  ),
                  const SizedBox(width: 10),
                  Text(DateConverter.compareDates(chat.createdAt ?? ''),
                      style: (unseen > 0 ? textBold : textRegular).copyWith(
                          fontSize: 13,
                          color: unseen > 0
                              ? look.garden.sandText
                              : palette.mutedText)),
                ]),
                if (isAway)
                  Text(
                      getTranslated(
                          isShut ? 'temporary_closed' : 'close_for_now',
                          context)!,
                      style: textBold.copyWith(
                          fontSize: 13.5,
                          height: 1.5,
                          color: look.garden.secondInk)),
                Row(children: [
                  Expanded(
                    child: Text(said,
                        maxLines: unseen > 0 ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: directionOf(said),
                        textAlign: beginningOf(context),
                        style: (unseen > 0 ? textMedium : textRegular).copyWith(
                            fontSize: 14.5,
                            height: 1.5,
                            color:
                                unseen > 0 ? palette.text : palette.mutedText)),
                  ),
                  if (unseen > 0) ...[
                    const SizedBox(width: 10),
                    LavkooCountMark(unseen),
                  ],
                ]),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
