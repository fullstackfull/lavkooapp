import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/order/widgets/order_shimmer_widget.dart';
import 'package:syriapharmacy/features/order/widgets/order_market_filter_widget.dart';
import 'package:syriapharmacy/features/order/widgets/order_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:syriapharmacy/common/basewidget/paginated_list_view_widget.dart';
import 'package:provider/provider.dart';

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
  ScrollController scrollController = ScrollController();
  bool isGuestMode =
      !Provider.of<AuthController>(Get.context!, listen: false).isLoggedIn();
  @override
  void initState() {
    if (!isGuestMode) {
      Provider.of<OrderController>(context, listen: false)
          .setIndex(0, notify: false);
      Provider.of<OrderController>(context, listen: false)
          .getOrderList(1, 'ongoing');
    }
    super.initState();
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
    final model = orders.orderModel;

    return PopScope(
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (didPop, result) {
        if (widget.fromPlaceOrder) _leave();
      },
      child: LavkooPage(
        screen: 'shop-orders',
        title: getTranslated('orders', context)!,
        controller: scrollController,
        hasBack: widget.isBacButtonExist,
        onBack: _leave,
        onRefresh: isGuestMode
            ? null
            : () => orders.getOrderList(1, orders.selectedType, refresh: true),
        slivers: isGuestMode
            ? [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: NotLoggedInWidget(
                    message:
                        getTranslated('to_view_the_order_history', context),
                    fromPage: widget.fromDashboard
                        ? '${RouterHelper.dashboardScreen}?page=orders'
                        : RouterHelper.orderScreen,
                  ),
                ),
              ]
            : [
                SliverToBoxAdapter(
                  child: LavkooSegments(
                    labels: [
                      for (final type in ['RUNNING', 'DELIVERED', 'CANCELED'])
                        getTranslated(type, context)!,
                    ],
                    index: orders.orderTypeIndex,
                    onSelect: orders.setIndex,
                  ),
                ),
                // Renders nothing unless this customer has orders in more than one market, which is every
                // customer while storefronts are off: the screen is unchanged until there is something to choose.
                const SliverToBoxAdapter(child: OrderMarketFilterWidget()),
                if (model == null)
                  const SliverFillRemaining(child: OrderShimmerWidget())
                else if (model.orders?.isEmpty ?? true)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: NoInternetOrDataScreenWidget(
                        isNoInternet: false,
                        icon: Images.noOrder,
                        message: 'no_order_found'),
                  )
                else
                  SliverToBoxAdapter(
                    child: PaginatedListView(
                      scrollController: scrollController,
                      onPaginate: (offset) async =>
                          orders.getOrderList(offset!, orders.selectedType),
                      totalSize: model.totalSize,
                      offset: int.tryParse(model.offset ?? '') ?? 1,
                      itemView: Column(children: [
                        for (final (index, order) in model.orders!.indexed)
                          OrderWidget(
                                  key: ValueKey(order.id), orderModel: order)
                              .animateListEntrance(index),
                      ]),
                    ),
                  ),
              ],
      ),
    );
  }
}
