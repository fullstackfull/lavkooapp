import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/image_diaglog_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/order_details/widgets/cancel_and_support_center_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/due_amount_card.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_amount_calculation.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_code_ticket.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_courier.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_details_bones.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_details_status_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_payment_bottomsheet_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_payment_facts.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_payment_info_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_state_stage.dart';
import 'package:syriapharmacy/features/order_details/widgets/ordered_product_list_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/seller_section_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/shipping_and_billing_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/shipping_info_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

class OrderDetailsScreen extends StatefulWidget {
  final bool isNotification;
  final int? orderId;
  final String? phone;
  final bool fromTrack;
  const OrderDetailsScreen(
      {super.key,
      required this.orderId,
      this.isNotification = false,
      this.phone,
      this.fromTrack = false});

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  void _loadData(BuildContext context) async {
    if (Provider.of<AuthController>(context, listen: false).isLoggedIn() &&
        !widget.fromTrack) {
      await Provider.of<OrderDetailsController>(Get.context!, listen: false)
          .getOrderDetails(widget.orderId.toString());
      await Provider.of<OrderController>(Get.context!, listen: false)
          .initTrackingInfo(widget.orderId.toString());
      await Provider.of<OrderDetailsController>(Get.context!, listen: false)
          .getOrderFromOrderId(widget.orderId.toString());
    } else {
      await Provider.of<OrderDetailsController>(Get.context!, listen: false)
          .trackOrder(
              orderId: widget.orderId.toString(),
              phoneNumber: widget.phone,
              isUpdate: false);
      await Provider.of<OrderDetailsController>(Get.context!, listen: false)
          .getOrderFromOrderId(widget.orderId.toString());
    }
    Provider.of<CheckoutController>(Get.context!, listen: false)
        .getOfflinePaymentList();
    await Provider.of<OrderDetailsController>(Get.context!, listen: false)
        .getTrackOrderDetailsId(orderId: widget.orderId.toString());
  }

  @override
  void initState() {
    super.initState();
    if (Provider.of<SplashController>(context, listen: false).configModel ==
        null) {
      Provider.of<SplashController>(context, listen: false)
          .initConfig(context, null, null)
          .then((value) {
        _loadData(Get.context!);
        Provider.of<OrderDetailsController>(Get.context!, listen: false)
            .digitalOnly(true);
      });
    } else {
      _loadData(context);
      Provider.of<OrderDetailsController>(context, listen: false)
          .digitalOnly(true);
    }
  }

  void _leave() {
    if (widget.isNotification || !Navigator.of(context).canPop()) {
      RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderDetailsController>();
    final isReady = context.watch<SplashController>().configModel != null &&
        orderProvider.orderDetails != null &&
        orderProvider.orders != null;
    final isUnreadable = !isReady && orderProvider.isUnreadable;
    final action =
        isReady ? OrderAction.of(context, orderProvider.orders) : null;

    return PopScope(
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (didPop, result) {
        context.read<OrderDetailsController>().emptyOrderDetails();
        if (widget.isNotification) {
          RouterHelper.getDashboardRoute(
              action: RouteAction.pushReplacement, page: 'home');
        }
      },
      child: LavkooPage(
        screen: 'shop-orders',
        title: widget.orderId == null
            ? getTranslated('order_details', context)!
            : '${getTranslated('order', context)} #${widget.orderId}',
        onBack: _leave,
        onRefresh: () async => _loadData(context),
        actions: const [OrderDetailsMenu()],
        bottom: action == null ? null : LavkooActionBar(child: action),
        slivers: [
          if (isReady)
            SliverList.list(children: _parts(orderProvider))
          else if (isUnreadable)
            SliverFillRemaining(hasScrollBody: false, child: _nothing())
          else
            SliverToBoxAdapter(child: _meanwhile()),
        ],
      ),
    );
  }

  Widget _nothing() => LavkooEmpty(
        scene: LavkooScene.searchNone,
        title: getTranslated('order_cannot_be_shown', context)!,
        note: getTranslated('order_cannot_be_shown_note', context),
        action: CustomButton(
            buttonText: getTranslated('retry', context),
            onTap: () => _loadData(context)),
      );

  /// Where the order stands is known at once to one who comes from the list of their orders.
  Widget _meanwhile() {
    final known = context
        .read<OrderController>()
        .orderModel
        ?.orders
        ?.where((order) => order.id == widget.orderId)
        .firstOrNull;

    return Column(children: [
      if (known != null) OrderStateStage(known),
      OrderDetailsBones(hasStage: known == null),
    ]);
  }

  /// What the customer asks of the page, in the order they ask it: how far it is, what they still owe, what is in it, what it cost, where it
  /// goes and who brings it.
  List<Widget> _parts(OrderDetailsController orderProvider) {
    final order = orderProvider.orders!;
    final lines = orderProvider.orderDetails!;
    final first = lines.firstOrNull;
    final isPos = order.orderType == 'POS';
    final asksForTheCode =
        context.read<SplashController>().configModel?.orderVerification == 1 &&
            !isPos;
    final code = order.verificationCode ?? '';
    final note = order.orderNote ?? '';
    final pictures = first?.verificationImages ?? const [];

    return [
      OrderStateStage(order,
          isDigital: lines.isNotEmpty &&
              lines.every(
                  (line) => line.productDetails?.productType == 'digital'),
          canBeFollowed: OrderAction.canBeFollowed(context, order)),
      ..._stillOpen(orderProvider, first?.latestEditHistory),
      if (asksForTheCode && code.isNotEmpty)
        OrderCodeTicket(code: code, status: order.orderStatus),
      SellerSectionWidget(order: orderProvider),
      OrderProductListWidget(
        orderType: order.orderType,
        fromTrack: widget.fromTrack,
        isGuest: order.isGuest!,
        orderId: order.id.toString(),
      ),
      if (first != null) _receipt(orderProvider, first),
      if (!isPos) ShippingAndBillingWidget(orderProvider: orderProvider),
      if (order.deliveryMan != null)
        OrderCourier(orderProvider)
      else if (order.deliveryServiceName != null)
        ShippingInfoWidget(order: orderProvider),
      if (pictures.isNotEmpty) _DeliveryPictures(order, pictures),
      if (!isPos && note.isNotEmpty) _Note(note),
      const OrderSupport(),
      const SizedBox(height: 10),
    ];
  }

  List<Widget> _stillOpen(
      OrderDetailsController orderProvider, OrderEditHistory? edit) {
    final first = orderProvider.orderDetails!.firstOrNull;
    if (edit == null || first?.order?.editedStatus != 1) return const [];

    final isToBePaid = (edit.orderDueAmount ?? 0) > 0 &&
        edit.orderDuePaymentMethod != 'cash_on_delivery' &&
        edit.orderDuePaymentStatus != 'paid' &&
        !(edit.orderDuePaymentMethod == 'offline_payment' &&
            edit.orderDuePaymentStatus == 'unpaid');
    final comesBack = (edit.orderReturnAmount ?? 0) > 0 &&
        edit.orderReturnPaymentStatus != 'returned';

    return [
      if (isToBePaid)
        AmountDueCard(
          showButton: true,
          title: getTranslated('pay_due_bill', context)!,
          price: PriceConverter.convertOrderPrice(context, edit.orderDueAmount!,
              market: orderProvider.orders!.market),
          description:
              getTranslated('after_editing_your_product_list', context)!,
          buttonText: getTranslated('pay_now', context)!,
          onTap: () => showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => OrderPaymentMethodBottomSheetWidget(
              onlyDigital: false,
              orderId: first!.orderId.toString(),
              payableAmount: edit.orderDueAmount!,
            ),
          ),
        ),
      if (comesBack)
        AmountDueCard(
          title: getTranslated('amount_to_be_returned', context)!,
          price: PriceConverter.convertOrderPrice(
              context, edit.orderReturnAmount!,
              market: orderProvider.orders!.market),
          description: getTranslated(
              'after_editing_your_product_list_you_will_receive_this',
              context)!,
          buttonText: '',
          onTap: null,
        ),
    ];
  }

  Widget _receipt(OrderDetailsController orderProvider, OrderDetailsModel first) {
    final order = orderProvider.orders!;
    final isPos = order.orderType == 'POS';
    double itemTotalAmount = 0;
    double discount = 0;
    for (final line in orderProvider.orderDetails!) {
      if (line.productDetails?.productType != null &&
          line.productDetails!.productType != "physical") {
        orderProvider.digitalOnly(false, isUpdate: false);
      }
      itemTotalAmount += line.price! * line.qty!;
      discount += line.discount!;
    }
    final double? eeDiscount = !isPos
        ? 0
        : order.extraDiscountType == 'percent'
            ? (itemTotalAmount - discount - (order.discountAmount ?? 0)) *
                (order.extraDiscount! / 100)
            : order.extraDiscount;

    return OrderAmountCalculation(
      orderProvider: orderProvider,
      itemTotalAmount: itemTotalAmount,
      discount: discount,
      eeDiscount: eeDiscount,
      shippingCost:
          first.order?.isShippingFree == 1 ? 0 : order.shippingCost ?? 0,
      tax: order.totalTaxAmount ?? 0,
      referAndEarnDiscount:
          isPos ? 0 : first.order?.referAndEarnDiscount ?? 0,
      child: Column(children: [
        OrderPaymentFacts(orderProvider),
        const OrderPaymentInfoWidget(),
      ]),
    );
  }
}

/// What the customer wrote to the shop with the order.
class _Note extends StatelessWidget {
  const _Note(this.words);

  final String words;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(24, 0, 16, 22),
      padding: const EdgeInsetsDirectional.only(start: 16),
      decoration: BoxDecoration(
          border: BorderDirectional(
              start: BorderSide(color: look.garden.sand, width: 2))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(getTranslated('order_note', context)!,
            style: tajawalHeavy.copyWith(
                fontSize: 15, height: 1.5, color: look.palette.text)),
        Text(words,
            style: textRegular.copyWith(
                fontSize: 14, height: 1.6, color: look.palette.text)),
      ]),
    );
  }
}

/// What the courier photographed at the door, one beside the other; each opens large.
class _DeliveryPictures extends StatelessWidget {
  const _DeliveryPictures(this.order, this.pictures);

  final Orders order;
  final List<VerificationImages> pictures;

  @override
  Widget build(BuildContext context) {
    final courier = order.deliveryMan;
    final outline = RoundOutline.all(16);

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LavkooHeading(
            '${getTranslated('picture_uploaded_by', context)} ${courier == null ? '' : '${courier.fName} ${courier.lName}'}'
                .trim()),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: pictures.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final picture = '${pictures[index].imageFullUrl?.path}';
              return LavkooPress(
                outline: outline,
                onTap: () => showDialog(
                    context: context,
                    builder: (_) => ImageDialog(imageUrl: picture)),
                child: LavkooWindow(
                  outline: outline,
                  child: CustomImageWidget(
                      width: 176,
                      height: 132,
                      fit: BoxFit.cover,
                      image: picture),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
