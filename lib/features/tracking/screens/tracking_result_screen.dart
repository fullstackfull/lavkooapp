import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/features/order/widgets/order_not_shown.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/order_details/domain/models/track_order_details_model.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_courier.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_details_widget.dart';
import 'package:syriapharmacy/features/refund/screens/guest_order_screen.dart';
import 'package:syriapharmacy/features/tracking/widgets/garden_road.dart';
import 'package:syriapharmacy/features/tracking/widgets/garden_sheet.dart';
import 'package:syriapharmacy/features/tracking/widgets/tracked_order.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Where an order is: its road through the garden, lit as far as it has come.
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
      if (mounted) _ask();
    });
  }

  Future<void> _ask() async {
    final tracking = context.read<OrderDetailsController>();
    final isKnown = _isShown(tracking.orders?.id);
    final hasAccount = context.read<AuthController>().isLoggedIn();

    await Future.wait([
      tracking.getTrackOrderDetailsId(orderId: widget.orderID),
      if (hasAccount && !isKnown) ...[
        tracking.getOrderFromOrderId(widget.orderID),
        tracking.getOrderDetails(widget.orderID),
      ],
    ]);
  }

  void _openAsAGuest(OrderDetailsController tracking) => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => GuestOrderScreen(
              orderId: widget.orderID,
              phone: tracking.trackedPhone!,
              lines: _lines(tracking))));

  bool _isShown(int? orderId) => '$orderId' == widget.orderID;

  @override
  Widget build(BuildContext context) {
    final tracking = context.watch<OrderDetailsController>();
    final model = tracking.trackOrderDetailsModel;
    final isUnknown = model == null && !tracking.searching;

    return LavkooPage(
      title: getTranslated('TRACK_ORDER', context)!,
      subtitle:
          '${getTranslated('your_order', context)} ${numbered(context, widget.orderID)}',
      isEmpty: isUnknown,
      onRefresh: _ask,
      slivers: [
        if (isUnknown)
          SliverFillRemaining(
            hasScrollBody: false,
            child: OrderNotShown(onAsk: _ask),
          )
        else
          SliverToBoxAdapter(child: _garden(tracking, model)),
        if (model != null) ...[
          if (_isWithTheCourier(tracking, model))
            SliverToBoxAdapter(child: OrderCourier(tracking)),
          if (_lines(tracking).any((line) => line.aGuestMayAsk) &&
              tracking.trackedPhone != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                child: CustomButton(
                    buttonText:
                        getTranslated('cancel_or_give_something_back', context),
                    onTap: () => _openAsAGuest(tracking)),
              ),
            ),
          for (final (index, line) in _files(tracking).indexed)
            SliverToBoxAdapter(
              child: OrderDetailsWidget(
                  orderDetailsModel: line,
                  isGuest: 1,
                  fromTrack: true,
                  callback: () {},
                  orderType: '',
                  paymentStatus: 'paid',
                  orderId: widget.orderID,
                  index: index),
            ),
        ],
      ],
    );
  }

  Widget _garden(
      OrderDetailsController tracking, TrackOrderDetailsModel? model) {
    final history = model?.history;
    if (model == null || history == null) {
      return const GardenSheet(
          garden: GardenRoad.dark(), child: _WhileItIsAsked());
    }

    final order = _isShown(tracking.orders?.id) ? tracking.orders : null;
    final reached = history.reached(order?.orderStatus);
    final ended = history.ended;

    return GardenSheet(
      garden: GardenRoad(
        stations: _stations(history, reached,
            isDigital: model.isDigitalOrder ?? false),
        exit: ended == null
            ? null
            : RoadStation(
                place: reached,
                name: getTranslated(ended.key, context)!,
                when: _hour(ended.dateTime),
                isBehind: true),
      ),
      child: TrackedOrder(
        status: ended == null
            ? OrderStage.way[reached]
            : ended.key!.replaceFirst('order_', ''),
        order: order,
        lines: _lines(tracking),
      ),
    );
  }

  List<RoadStation> _stations(TrackingHistory history, int reached,
          {required bool isDigital}) =>
      [
        for (final (place, name, time) in [
          (0, 'order_placed', history.orderPlaced?.dateTime),
          (1, 'order_confirmed', history.orderConfirmed?.dateTime),
          // What is read on a screen is neither packed nor carried.
          if (!isDigital) ...[
            (
              2,
              'preparing_for_shipment',
              history.preparingForShipment?.dateTime
            ),
            (3, 'order_is_on_the_way', history.orderIsOnTheWay?.dateTime),
          ],
          (4, 'order_delivered', history.orderDelivered?.dateTime),
        ])
          RoadStation(
              place: place,
              name: getTranslated(name, context)!,
              when: _hour(time),
              isBehind: place <= reached),
      ];

  String? _hour(String? time) => switch (DateTime.tryParse(time ?? '')) {
        final moment? => DateConverter.shortMomentOf(moment),
        null => null,
      };

  List<OrderDetailsModel> _lines(OrderDetailsController tracking) => [
        for (final line in tracking.orderDetails ?? const <OrderDetailsModel>[])
          if (_isShown(line.orderId)) line
      ];

  /// While the order is on its way its courier can be reached from here.
  bool _isWithTheCourier(
          OrderDetailsController tracking, TrackOrderDetailsModel model) =>
      _isShown(tracking.orders?.id) &&
      tracking.orders?.deliveryMan != null &&
      model.history?.ended == null &&
      model.history?.reached(tracking.orders?.orderStatus) ==
          OrderStage.way.indexOf('out_for_delivery');

  /// What a buyer without an account has paid for and can download: this page is the only one of theirs that shows the order.
  List<OrderDetailsModel> _files(OrderDetailsController tracking) =>
      context.read<AuthController>().isLoggedIn()
          ? const []
          : [
              for (final line in _lines(tracking))
                if (line.paymentStatus == 'paid' &&
                    line.productDetails?.productType == 'digital')
                  line
            ];
}

class _WhileItIsAsked extends StatelessWidget {
  const _WhileItIsAsked();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LavkooBone.line(26, share: .5),
            const SizedBox(height: 12),
            LavkooBone.line(14, share: .72),
            const SizedBox(height: 18),
            const LavkooBone(height: 78),
          ],
        ),
      );
}
