import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/shop/widgets/seller_card.dart';
import 'package:syriapharmacy/features/chat/domain/models/chat_model.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

class ChatItemWidget extends StatefulWidget {
  final Chat? chat;
  final ChatController chatProvider;
  final Function callBack;
  const ChatItemWidget(
      {super.key,
      this.chat,
      required this.chatProvider,
      required this.callBack});

  @override
  State<ChatItemWidget> createState() => _ChatItemWidgetState();
}

class _ChatItemWidgetState extends State<ChatItemWidget> {
  String? baseUrl = '', image = '', call = '', name = '';
  int? id;
  bool vacationIsOn = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final SplashController splashController =
        Provider.of<SplashController>(context, listen: false);

    image = widget.chatProvider.userTypeIndex != 0
        ? widget.chat!.sellerInfo != null
            ? widget.chat?.sellerInfo?.shops![0].imageFullUrl?.path
            : ''
        : widget.chat?.deliveryMan?.imageFullUrl?.path ?? '';

    call = widget.chatProvider.userTypeIndex != 0
        ? ''
        : '${widget.chat!.deliveryMan?.code}${widget.chat!.deliveryMan?.phone}';

    id = widget.chatProvider.userTypeIndex != 0
        ? widget.chat?.sellerId ?? widget.chat?.adminId
        : widget.chat!.deliveryManId;
    if (widget.chatProvider.userTypeIndex != 0) {
      if (widget.chat!.sellerInfo != null && widget.chat?.adminId == null) {
        name = widget.chat!.sellerInfo!.shops![0].name ?? '';
      } else if (widget.chat?.adminId == 0) {
        name = splashController.configModel?.inHouseShop?.name;
      } else {
        name = getTranslated('shop_not_found', context) ?? 'Shop not found';
      }
    } else {
      name =
          "${widget.chat!.deliveryMan?.fName ?? ''} ${widget.chat!.deliveryMan?.lName ?? ''}";
    }

    if (widget.chatProvider.userTypeIndex != 0) {
      if (widget.chat?.sellerInfo?.shops![0].vacationEndDate != null) {
        vacationIsOn = ShopHelper.isVacationActive(
          context,
          startDate: DateTime.parse(
              widget.chat!.sellerInfo!.shops![0].vacationStartDate!),
          endDate: DateTime.parse(
              widget.chat!.sellerInfo!.shops![0].vacationEndDate!),
          vacationDurationType:
              widget.chat!.sellerInfo!.shops![0].vacationDurationType,
          vacationStatus: widget.chat!.sellerInfo!.shops![0].vacationStatus,
          isInHouseSeller: false,
        );
      }

      if (widget.chat?.adminId == 0 &&
          (splashController.configModel?.inhouseVacationAdd?.status ?? false)) {
        final inHouseVacationAdd =
            Provider.of<SplashController>(Get.context!, listen: false)
                .configModel
                ?.inhouseVacationAdd;
        vacationIsOn = ShopHelper.isVacationActive(
          context,
          startDate: inHouseVacationAdd?.vacationStartDate,
          endDate: inHouseVacationAdd?.vacationEndDate,
          vacationDurationType: inHouseVacationAdd?.vacationDurationType,
          vacationStatus: inHouseVacationAdd?.status,
          isInHouseSeller: true,
        );
      }
    }

    final chatController = context.watch<ChatController>();
    final palette = LavkooLook.of(context).palette;
    final isOwn = widget.chat?.adminId == 0;
    final own = splashController.configModel?.inHouseShop;
    final unseen = widget.chat!.unseenMessageCount ?? 0;
    final isShut = isShopTemporaryClose(splashController);
    final picture = isOwn ? '${own?.imageFullUrl?.path}' : '$image';

    return Material(
      color: unseen > 0 ? palette.surfaceAlt : Colors.transparent,
      child: InkWell(
        onTap: () {
          chatController.seenMessage(
            context,
            id,
            id,
          );
          if ((name!.trim().isEmpty ||
                  name == (getTranslated('shop_not_found', context) ?? 'Shop not found') ||
                  name!.trim() == '') &&
              widget.chat?.adminId == null) {
            showCustomSnackBarWidget(
                getTranslated('user_account_was_deleted', context),
                Get.context!,
                snackBarType: SnackBarType.error);
          } else {
            widget.callBack();
            RouterHelper.getChatScreenRoute(
              action: RouteAction.push,
              id: id,
              name: name ?? '',
              image: (widget.chat?.adminId == 0)
                  ? "${splashController.configModel?.inHouseShop?.imageFullUrl?.path}"
                  : '$image',
              isDelivery: widget.chatProvider.userTypeIndex == 0,
              phone: call,
              isShopOnVacation:
                  widget.chatProvider.userTypeIndex == 0 ? false : vacationIsOn,
              isShopTemporaryClosed: widget.chatProvider.userTypeIndex == 0
                  ? false
                  : widget.chat?.adminId == 0
                      ? splashController
                              .configModel?.inhouseTemporaryClose?.status ??
                          false
                      : widget.chat?.sellerInfo?.shops?[0].temporaryClose ??
                          false,
              userType: widget.chatProvider.userTypeIndex,
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            widget.chatProvider.userTypeIndex == 0
                ? ClipOval(
                    child: CustomImageWidget(
                        image: picture, width: 56, height: 56))
                : ShopFace(
                    size: 56, picture: picture, isShut: isShut || vacationIsOn),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text((isOwn ? own?.name : name) ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textBold.copyWith(
                                fontSize: 15.5, color: palette.text)),
                      ),
                      const SizedBox(width: 8),
                      Text(
                          DateConverter.compareDates(
                              widget.chat?.createdAt ?? ''),
                          style: textRegular.copyWith(
                              fontSize: 12.5,
                              color: unseen > 0
                                  ? palette.primary
                                  : palette.mutedText)),
                    ]),
                    if (isShut || vacationIsOn)
                      Text(
                          getTranslated(
                              isShut ? 'temporary_closed' : 'close_for_now',
                              context)!,
                          style: textMedium.copyWith(
                              fontSize: 12.5,
                              height: 1.6,
                              color: palette.error)),
                    const SizedBox(height: 4),
                    Row(children: [
                      Expanded(
                        child: Text(
                            widget.chat!.message ??
                                getTranslated('sent_attachment', context)!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: (unseen > 0 ? textMedium : textRegular)
                                .copyWith(
                                    fontSize: 14,
                                    height: 1.5,
                                    color: unseen > 0
                                        ? palette.text
                                        : palette.mutedText)),
                      ),
                      if (unseen > 0) ...[
                        const SizedBox(width: 10),
                        LavkooCount(unseen),
                      ],
                    ]),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }

  bool isShopTemporaryClose(SplashController splashController) =>
      widget.chat?.sellerInfo?.shops?[0].temporaryClose ??
      false ||
          ((widget.chat?.adminId == 0) &&
              (splashController.configModel?.inhouseTemporaryClose?.status ??
                  false));
}
