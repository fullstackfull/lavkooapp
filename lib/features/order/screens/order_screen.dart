import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_tabs.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart';
import 'package:syriapharmacy/features/order/widgets/order_market_filter_widget.dart';
import 'package:syriapharmacy/features/order/widgets/order_on_its_way.dart';
import 'package:syriapharmacy/features/order/widgets/order_shimmer_widget.dart';
import 'package:syriapharmacy/features/order/widgets/order_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// The orders of the customer: the one that is nearest to their door on its road, and the others each on a shelf.
class OrderScreen extends StatefulWidget {
  final bool isBacButtonExist;
  final bool fromDashboard;
  final bool fromPlaceOrder;
  const OrderScreen(
      {super.key,
      this.isBacButtonExist = true,
      this.fromDashboard = false,
      this.fromPlaceOrder = false});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  final ScrollController _scroll = ScrollController();
  final bool _isGuest =
      !Provider.of<AuthController>(Get.context!, listen: false).isLoggedIn();

  static const List<String> _kinds = ['RUNNING', 'DELIVERED', 'CANCELED'];

  @override
  void initState() {
    super.initState();
    if (!_isGuest) {
      Provider.of<OrderController>(context, listen: false)
          .setIndex(0, notify: false);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _leave() {
    if (widget.fromPlaceOrder) {
      RouterHelper.getDashboardRoute(
          action: RouteAction.pushReplacement, page: 'home');
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderController>();

    return PopScope(
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (didPop, result) {
        if (widget.fromPlaceOrder) _leave();
      },
      child: LavkooPage(
        screen: 'shop-orders',
        title: getTranslated('orders', context)!,
        controller: _scroll,
        hasBack: widget.isBacButtonExist,
        onBack: _leave,
        onRefresh: _isGuest
            ? null
            : () => orders.getOrderList(1, orders.selectedType, refresh: true),
        slivers: _isGuest ? [_signIn()] : _history(orders),
      ),
    );
  }

  Widget _signIn() => SliverFillRemaining(
        hasScrollBody: false,
        child: NotLoggedInWidget(
          message: getTranslated('to_view_the_order_history', context),
          fromPage: widget.fromDashboard
              ? '${RouterHelper.dashboardScreen}?page=orders'
              : RouterHelper.orderScreen,
        ),
      );

  List<Widget> _history(OrderController orders) {
    final model = orders.orderModel;

    return [
      SliverToBoxAdapter(
        child: LavkooTabs(
          labels: [for (final kind in _kinds) getTranslated(kind, context)!],
          index: orders.orderTypeIndex,
          onSelect: orders.setIndex,
        ),
      ),
      // Renders nothing unless this customer has orders in more than one market, which is every
      // customer while storefronts are off: the screen is unchanged until there is something to choose.
      const SliverToBoxAdapter(child: OrderMarketFilterWidget()),
      const SliverToBoxAdapter(child: SizedBox(height: 10)),
      if (orders.isHistoryMissing)
        SliverFillRemaining(
            hasScrollBody: false,
            child: LavkooAskAgain(
                onAsk: () =>
                    orders.getOrderList(1, orders.selectedType, refresh: true)))
      else if (model == null)
        const SliverToBoxAdapter(child: OrderShimmerWidget())
      else if (model.orders?.isEmpty ?? true)
        SliverFillRemaining(
            hasScrollBody: false, child: _nothing(orders.orderTypeIndex))
      else
        LavkooPager(
          controller: _scroll,
          onPaginate: (offset) =>
              orders.getOrderList(offset, orders.selectedType),
          totalSize: model.totalSize,
          offset: int.tryParse(model.offset ?? '') ?? 1,
          sliver: SliverToBoxAdapter(
              child: _shelves(orders.orderTypeIndex, model.orders!)),
        ),
    ];
  }

  Widget _shelves(int kind, List<Orders> all) {
    // Chosen among the first page alone, so that reading on never puts another one in its place.
    final nearest = kind == 0 ? OrderOnItsWay.of(all.take(10)) : null;
    final others = all.where((order) => order != nearest);

    return Column(children: [
      if (nearest != null) OrderOnItsWay(nearest, key: ValueKey(nearest.id)),
      for (final (index, order) in others.indexed)
        OrderWidget(key: ValueKey(order.id), orderModel: order)
            .animateListEntrance(index),
    ]);
  }

  /// Each kind of order is missed in its own words; only where one would order more does the way to the shop stand.
  Widget _nothing(int kind) => NoInternetOrDataScreenWidget(
        isNoInternet: false,
        scene: const [
          LavkooScene.van,
          LavkooScene.parcelOpen,
          LavkooScene.rings
        ][kind],
        message: const [
          'no_order_on_its_way',
          'no_order_delivered_yet',
          'no_order_cancelled'
        ][kind],
        note: kind == 0 ? 'no_order_on_its_way_note' : null,
        action: kind == 2
            ? null
            : CustomButton(
                buttonText: getTranslated('explore_more_items', context),
                onTap: () => RouterHelper.getDashboardRoute(
                    action: RouteAction.pushReplacement, page: 'home')),
      );
}
