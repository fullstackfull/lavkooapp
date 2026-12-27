import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/features/order_details/widgets/cal_chat_widget.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/order_details/domain/models/track_order_details_model.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_details_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:provider/provider.dart';

class TrackingResultScreen extends StatefulWidget {
  final String orderID;
  const TrackingResultScreen({super.key, required this.orderID});

  @override
  State<TrackingResultScreen> createState() => _TrackingResultScreenState();
}

class _TrackingResultScreenState extends State<TrackingResultScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context
            .read<OrderDetailsController>()
            .getTrackOrderDetailsId(orderId: widget.orderID);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tracking = context.watch<OrderDetailsController>();
    final model = tracking.trackOrderDetailsModel;
    final history = model?.history;

    return LavkooPage(
      title: getTranslated('TRACK_ORDER', context)!,
      subtitle: '${getTranslated('your_order', context)} #${widget.orderID}',
      slivers: [
        SliverToBoxAdapter(
          child: model == null
              ? tracking.searching
                  ? const LavkooSkeleton(
                      count: 1, height: 360, hasPicture: false)
                  : const NoInternetOrDataScreenWidget(
                      isNoInternet: false,
                      message: 'no_order_found',
                      icon: Images.noOrder)
              : LavkooPanel(
                  margin: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                  padding: const EdgeInsets.all(20),
                  child: LavkooSteps(steps: _steps(tracking, history)),
                ),
        ),
        if (model != null && _files(tracking).isNotEmpty)
          SliverToBoxAdapter(
            child: LavkooPanel(
              padding: EdgeInsets.zero,
              child: Column(children: [
                for (final (index, line) in _files(tracking).indexed)
                  OrderDetailsWidget(
                      orderDetailsModel: line,
                      isGuest: 1,
                      fromTrack: true,
                      callback: () {},
                      orderType: '',
                      paymentStatus: 'paid',
                      orderId: widget.orderID,
                      index: index),
              ]),
            ),
          ),
      ],
    );
  }

  /// What a buyer without an account has paid for and can download: this page is the only one of theirs that shows the order.
  List<OrderDetailsModel> _files(OrderDetailsController tracking) =>
      context.read<AuthController>().isLoggedIn()
          ? const []
          : [
              for (final line in tracking.orderDetails ?? const [])
                if ('${line.orderId}' == widget.orderID &&
                    line.paymentStatus == 'paid' &&
                    line.productDetails?.productType == 'digital')
                  line
            ];

  /// The stations of the order, and where it left them when it did: a cancelled order goes no further than the station it was cancelled at.
  List<LavkooStep> _steps(
      OrderDetailsController tracking, TrackingHistory? history) {
    final isDigital = tracking.trackOrderDetailsModel?.isDigitalOrder ?? false;
    final ended = [
      history?.orderFailed,
      history?.orderReturned,
      history?.orderCanceled,
    ].where((one) => one?.status ?? false).firstOrNull;

    final stations = [
      (
        'order_placed',
        Icons.receipt_long_rounded,
        true,
        history?.orderPlaced?.dateTime
      ),
      (
        'order_confirmed',
        Icons.verified_outlined,
        history?.orderConfirmed?.status,
        history?.orderConfirmed?.dateTime
      ),
      if (!isDigital) ...[
        (
          'preparing_for_shipment',
          Icons.inventory_2_outlined,
          history?.preparingForShipment?.status,
          history?.preparingForShipment?.dateTime
        ),
        (
          'order_is_on_the_way',
          Icons.local_shipping_outlined,
          history?.orderIsOnTheWay?.status,
          history?.orderIsOnTheWay?.dateTime
        ),
      ],
      (
        'order_delivered',
        Icons.home_outlined,
        history?.orderDelivered?.status,
        history?.orderDelivered?.dateTime
      ),
    ];

    final steps = <LavkooStep>[];
    for (final (index, (name, icon, done, time)) in stations.indexed) {
      final isDone = done ?? false;
      final isNextDone =
          index + 1 < stations.length && (stations[index + 1].$3 ?? false);
      steps.add(LavkooStep(
        title: '${getTranslated(name, context)}',
        icon: icon,
        isDone: isDone,
        note: time == null
            ? null
            : DateConverter.dateTimeStringToDateAndTime(time),
        // While the order is on its way its courier can be reached from here.
        child: name == 'order_is_on_the_way' &&
                isDone &&
                !isNextDone &&
                ended == null &&
                '${tracking.orders?.id}' == widget.orderID &&
                tracking.orders?.deliveryMan != null
            ? CallAndChatWidget(
                orderProvider: tracking, orderModel: tracking.orders)
            : null,
      ));
      if (ended != null && isDone && !isNextDone) {
        steps.add(LavkooStep(
          title: '${getTranslated(ended.key, context)}',
          icon: Icons.close_rounded,
          isDone: true,
          hasFailed: true,
          note: ended.dateTime == null
              ? null
              : DateConverter.dateTimeStringToDateAndTime(ended.dateTime!),
        ));
      }
    }
    return steps;
  }
}
