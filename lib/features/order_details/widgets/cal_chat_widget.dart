import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class CallAndChatWidget extends StatelessWidget {
  final OrderDetailsController? orderProvider;
  final Orders? orderModel;
  final bool isSeller;
  const CallAndChatWidget(
      {super.key, this.orderProvider, this.isSeller = false, this.orderModel});

  @override
  Widget build(BuildContext context) {
    String? phone = isSeller
        ? orderProvider!.orderDetails![0].seller!.phone
        : (orderModel?.deliveryMan?.countryCode ?? '') +
            (orderModel?.deliveryMan?.phone ?? '');
    String? name = isSeller
        ? orderProvider!.orderDetails![0].seller!.shop!.name
        : '${orderModel!.deliveryMan!.fName!} ${orderModel!.deliveryMan!.lName!}';
    int? id = isSeller
        ? orderProvider!.orderDetails![0].seller!.id
        : orderModel!.deliveryMan!.id;
    String? image = isSeller
        ? orderProvider!.orderDetails![0].seller!.imageFullUrl?.path
        : orderModel!.deliveryMan!.imageFullUrl?.path;

    return Row(mainAxisSize: MainAxisSize.min, children: [
      LavkooRoundButton(
        icon: Icons.call_outlined,
        label: getTranslated('call', context)!,
        onTap: () => _launchUrl("tel:$phone"),
      ),
      LavkooRoundButton(
        icon: Icons.chat_bubble_outline_rounded,
        label: getTranslated('chat', context)!,
        onTap: () {
          Provider.of<ChatController>(context, listen: false)
              .setUserTypeIndex(context, isSeller ? 1 : 0);
          RouterHelper.getChatScreenRoute(
            action: RouteAction.push,
            image: image,
            id: id,
            name: name ?? '',
            userType: isSeller ? 1 : 0,
            isShopTemporaryClosed: isSeller
                ? orderProvider!
                        .orderDetails![0].seller?.shop?.temporaryClose ??
                    false
                : false,
            isShopOnVacation: isSeller
                ? ShopHelper.isVacationActive(
                    context,
                    startDate: orderProvider
                        ?.orderDetails?[0].seller?.shop?.vacationStartDate,
                    endDate: orderProvider
                        ?.orderDetails?[0].seller?.shop?.vacationEndDate,
                    vacationDurationType: orderProvider
                        ?.orderDetails?[0].seller?.shop?.vacationDurationType,
                    vacationStatus: orderProvider
                        ?.orderDetails?[0].seller?.shop?.vacationStatus,
                    isInHouseSeller: false,
                  )
                : false,
          );
        },
      ),
    ]);
  }
}

Future<void> _launchUrl(String url) async {
  if (!await launchUrl(Uri.parse(url))) {
    throw 'Could not launch $url';
  }
}
