import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/offline_payment/widgets/offline_payment_section_widget.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/widgets/cal_chat_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/cancel_and_support_center_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/delivery_man_review_dialog_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/due_amount_card.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_amount_calculation.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_details_status_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_payment_bottomsheet_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_payment_info_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/ordered_product_list_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/seller_section_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/shipping_and_billing_widget.dart';
import 'package:syriapharmacy/features/order_details/widgets/shipping_info_widget.dart';
import 'package:syriapharmacy/features/review/controllers/review_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/image_diaglog_widget.dart';
import 'package:syriapharmacy/helper/payment_method_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:provider/provider.dart';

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
        title: isReady
            ? '${getTranslated('order', context)} #${orderProvider.orders!.id}'
            : getTranslated('order_details', context)!,
        onBack: _leave,
        onRefresh: () async => _loadData(context),
        actions: const [OrderDetailsMenu()],
        bottom: action == null ? null : LavkooActionBar(child: action),
        slivers: [
          if (isReady)
            SliverList.list(children: _parts(orderProvider))
          else
            const SliverToBoxAdapter(child: LavkooSkeleton()),
        ],
      ),
    );
  }

  /// What the customer asks of the page, in the order they ask it: how far it is, what they still owe, what is in it, what it cost, where it
  /// goes and who brings it.
  List<Widget> _parts(OrderDetailsController orderProvider) {
    final order = orderProvider.orders!;
    final lines = orderProvider.orderDetails!;
    final first = lines.firstOrNull;
    final edit = first?.latestEditHistory;
    final isPos = order.orderType == 'POS';
    final isEdited = first?.order?.editedStatus == 1;

    double itemTotalAmount = 0;
    double discount = 0;
    double? eeDiscount = 0;
    double referAndEarnDiscount = 0;
    for (final line in lines) {
      if (line.productDetails?.productType != null &&
          line.productDetails!.productType != "physical") {
        orderProvider.digitalOnly(false, isUpdate: false);
      }
      itemTotalAmount += line.price! * line.qty!;
      discount += line.discount!;
    }
    if (first != null) {
      if (isPos) {
        eeDiscount = order.extraDiscountType == 'percent'
            ? (itemTotalAmount - discount - (order.discountAmount ?? 0)) *
                (order.extraDiscount! / 100)
            : order.extraDiscount;
      } else {
        referAndEarnDiscount = first.order?.referAndEarnDiscount ?? 0;
      }
    }

    final owes = isEdited &&
        (edit?.orderDueAmount ?? 0) > 0 &&
        edit!.orderDuePaymentMethod != 'cash_on_delivery' &&
        edit.orderDuePaymentStatus != 'paid' &&
        !(edit.orderDuePaymentMethod == 'offline_payment' &&
            edit.orderDuePaymentStatus == 'unpaid');
    final isOwed = isEdited &&
        (edit?.orderReturnAmount ?? 0) > 0 &&
        edit?.orderReturnPaymentStatus != 'returned';
    final pictures = first?.verificationImages ?? const [];

    return [
      _State(status: order.orderStatus),
      if (owes)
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
      if (isOwed)
        AmountDueCard(
          title: getTranslated('amount_to_be_returned', context)!,
          price: PriceConverter.convertOrderPrice(
              context, edit!.orderReturnAmount!,
              market: orderProvider.orders!.market),
          description: getTranslated(
              'after_editing_your_product_list_you_will_receive_this',
              context)!,
          buttonText: '',
          onTap: null,
        ),
      LavkooPanel(
        padding: EdgeInsets.zero,
        child: Column(children: [
          SellerSectionWidget(order: orderProvider),
          Divider(
              height: 1,
              thickness: .8,
              color: LavkooLook.of(context).palette.border),
          OrderProductListWidget(
            orderType: order.orderType,
            fromTrack: widget.fromTrack,
            isGuest: order.isGuest!,
            orderId: order.id.toString(),
          ),
        ]),
      ),
      if (first != null)
        OrderAmountCalculation(
            orderProvider: orderProvider,
            itemTotalAmount: itemTotalAmount,
            discount: discount,
            eeDiscount: eeDiscount,
            shippingCost:
                first.order?.isShippingFree == 1 ? 0 : order.shippingCost ?? 0,
            tax: order.totalTaxAmount ?? 0,
            referAndEarnDiscount: referAndEarnDiscount),
      _Payment(orderProvider),
      const OrderPaymentInfoWidget(),
      if (!isPos) ShippingAndBillingWidget(orderProvider: orderProvider),
      if (!isPos && (order.orderNote ?? '').isNotEmpty)
        LavkooPanel(
          title: '${getTranslated('order_note', context)}',
          icon: Icons.sticky_note_2_outlined,
          child: Text(order.orderNote!,
              style: textRegular.copyWith(
                  fontSize: 14,
                  height: 1.6,
                  color: LavkooLook.of(context).palette.text)),
        ),
      if (order.deliveryMan != null)
        _Courier(orderProvider)
      else if (order.deliveryServiceName != null)
        ShippingInfoWidget(order: orderProvider),
      if (pictures.isNotEmpty)
        LavkooPanel(
          title:
              '${getTranslated('picture_uploaded_by', context)} ${order.deliveryMan != null ? '${order.deliveryMan!.fName} ${order.deliveryMan!.lName}' : ''}',
          child: SizedBox(
            height: 120,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: pictures.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) => InkWell(
                onTap: () => showDialog(
                    context: context,
                    builder: (_) => ImageDialog(
                        imageUrl: '${pictures[index].imageFullUrl?.path}')),
                child: ClipRRect(
                  borderRadius: LavkooLook.of(context).innerCorners,
                  child: CustomImageWidget(
                      width: 170,
                      height: 120,
                      fit: BoxFit.cover,
                      image: '${pictures[index].imageFullUrl?.path}'),
                ),
              ),
            ),
          ),
        ),
      const OrderSupport(),
    ];
  }
}

/// Where the order stands, in a word and on the way it takes.
class _State extends StatelessWidget {
  const _State({required this.status});

  final String? status;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final reached = OrderStage.reached(status);
    final hasArrived = reached == OrderStage.way.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Text('${getTranslated('your_order_is', context)} ',
              style:
                  textRegular.copyWith(fontSize: 15, color: palette.mutedText)),
          Flexible(
            child: LavkooStatus(getTranslated(status, context) ?? status ?? '',
                tone: OrderStage.tone(status)),
          ),
        ]),
        if (reached != null) ...[
          const SizedBox(height: 16),
          ExcludeSemantics(
            child: Row(children: [
              for (final (at, icon) in const [
                Icons.receipt_long_rounded,
                Icons.check_rounded,
                Icons.inventory_2_outlined,
                Icons.local_shipping_outlined,
                Icons.home_outlined,
              ].indexed) ...[
                if (at > 0)
                  Expanded(
                    child: Container(
                        height: 3,
                        color: at < reached
                            ? (hasArrived ? palette.success : palette.primary)
                            : palette.border),
                  ),
                AnimatedContainer(
                  duration: LavkooMotion.of(context).duration,
                  width: at == reached - 1 ? 44 : 34,
                  height: at == reached - 1 ? 44 : 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: at >= reached
                        ? palette.surfaceAlt
                        : hasArrived
                            ? palette.success
                            : palette.primary,
                    border: at == reached - 1
                        ? Border.all(color: palette.accent, width: 2.5)
                        : null,
                  ),
                  child: Icon(icon,
                      size: at == reached - 1 ? 20 : 16,
                      color: at < reached
                          ? (hasArrived ? palette.surface : palette.onPrimary)
                          : palette.mutedText),
                ),
              ],
            ]),
          ),
        ],
      ]),
    );
  }
}

/// How the order was paid, and how what was added or taken off it afterwards was.
class _Payment extends StatelessWidget {
  const _Payment(this.orderProvider);

  final OrderDetailsController orderProvider;

  @override
  Widget build(BuildContext context) {
    final order = orderProvider.orders!;
    final first = orderProvider.orderDetails?.firstOrNull;
    final edit = first?.latestEditHistory;
    final hasEdit = edit != null &&
        !(order.paymentStatus == 'unpaid' &&
            order.paymentMethod == 'cash_on_delivery');

    return LavkooPanel(
      title: getTranslated('payment_info', context),
      icon: Icons.credit_card_rounded,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _status(context, 'payment_status_title', order.paymentStatus),
        LavkooFact(getTranslated('payment_method', context) ?? '',
            paymentMethodWords(context, order.paymentMethod!)),
        if (first?.order?.offlinePayments != null)
          OfflinePaymentSection(orderProvider: orderProvider),
        if (hasEdit) ...[
          Divider(
              height: 26,
              thickness: .8,
              color: LavkooLook.of(context).palette.border),
          Text(getTranslated('another_payment_info', context) ?? '',
              style: textBold.copyWith(
                  fontSize: 15, color: LavkooLook.of(context).palette.text)),
          const SizedBox(height: 6),
          if ((edit.orderDuePaymentStatus ?? '').isNotEmpty &&
              (edit.orderDueAmount ?? 0) > 0)
            _status(context, 'payment_status', edit.orderDuePaymentStatus),
          if ((edit.orderReturnPaymentStatus ?? '').isNotEmpty &&
              (edit.orderReturnAmount ?? 0) > 0)
            _status(context, 'payment_status', edit.orderReturnPaymentStatus),
          for (final method in [
            edit.orderDuePaymentMethod,
            edit.orderReturnPaymentMethod
          ])
            if (method != null)
              LavkooFact(getTranslated('payment_method', context) ?? '',
                  paymentMethodWords(context, method)),
          if (edit.orderDuePaymentInfo != null)
            CustomerPaymentSection(orderProvider: orderProvider),
        ],
      ]),
    );
  }

  Widget _status(BuildContext context, String name, String? status) {
    final isSettled = status == 'paid' || status == 'returned';

    return LavkooFact(
      getTranslated(name, context) ?? '',
      '',
      child: LavkooStatus(
        status == null || status.isEmpty
            ? 'Digital Payment'
            : getTranslated(status, context) ?? status,
        tone: isSettled ? LavkooTone.good : LavkooTone.bad,
      ),
    );
  }
}

/// Who brings the order: called and written to while it is on its way, reviewed once it has arrived.
class _Courier extends StatelessWidget {
  const _Courier(this.orderProvider);

  final OrderDetailsController orderProvider;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final order = orderProvider.orders!;
    final courier = order.deliveryMan!;
    final review =
        orderProvider.orderDetails?.firstOrNull?.order?.deliveryManReview;

    return LavkooPanel(
      title: '${getTranslated('shipping_info', context)}',
      icon: Icons.local_shipping_outlined,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          ClipOval(
            child: CustomImageWidget(
                image: '${courier.imageFullUrl?.path}',
                width: 48,
                height: 48,
                fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${courier.fName} ${courier.lName}',
                    style:
                        textBold.copyWith(fontSize: 15, color: palette.text)),
                if (order.deliverymanAssignedAt != null)
                  Text(
                      '${getTranslated('assign', context)!} : '
                      '${DateConverter.localToIsoString(DateTime.tryParse(order.deliverymanAssignedAt ?? '') ?? DateTime.now())}',
                      style: textRegular.copyWith(
                          fontSize: 12.5, color: palette.mutedText)),
              ],
            ),
          ),
          if (order.orderStatus != 'delivered')
            CallAndChatWidget(orderProvider: orderProvider, orderModel: order),
        ]),
        if (order.orderStatus == 'delivered') ...[
          const SizedBox(height: 14),
          CustomButton(
            buttonText:
                '${getTranslated(review != null ? 'update_review' : 'review', context)}',
            onTap: () {
              context.read<ReviewController>().removeData();
              showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => DeliveryManReviewDialogWidget(
                        deliverymanAssignedAt: order.deliverymanAssignedAt,
                        existingDeliveryManReview: review,
                        deliveryMan: courier,
                        orderId: order.id.toString(),
                        callback: () => showCustomSnackBarWidget(
                            getTranslated(
                                'review_submitted_successfully', context)!,
                            context,
                            snackBarType: SnackBarType.success),
                      ));
            },
          ),
        ],
      ]),
    );
  }
}
