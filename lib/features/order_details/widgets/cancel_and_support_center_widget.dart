import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart';
import 'package:syriapharmacy/features/order_details/widgets/cancel_order_dialog_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/reorder/controllers/re_order_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// The one thing an order can be asked to do in the state it is in: be cancelled, be ordered again, or be followed. None for a sale at the
/// counter, for an order of someone else and for one that has ended otherwise.
class OrderAction extends StatelessWidget {
  const OrderAction._(this._order, this._kind);

  final Orders _order;
  final String _kind;

  static OrderAction? of(BuildContext context, Orders? order) {
    if (order == null || order.orderType == 'POS') return null;
    final isTheirs = order.customerId ==
        int.tryParse(context.read<ProfileController>().userID);
    if (!isTheirs) return null;
    if (order.orderStatus == 'pending') {
      return OrderAction._(order, 'cancel_order');
    }
    if (!context.read<AuthController>().isLoggedIn()) return null;
    if (order.orderStatus == 'delivered') {
      return OrderAction._(order, 're_order');
    }
    if (order.orderStatus == 'canceled' ||
        order.orderStatus == 'returned' ||
        order.orderStatus == 'fail_to_delivered') {
      return null;
    }
    return OrderAction._(order, 'TRACK_ORDER');
  }

  /// Whether the way of [order] can be looked at by whoever holds the phone.
  static bool canBeFollowed(BuildContext context, Orders order) {
    final kind = of(context, order)?._kind;
    return kind == 'TRACK_ORDER' ||
        kind == 'cancel_order' && context.read<AuthController>().isLoggedIn();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final label = getTranslated(_kind, context)!;

    return switch (_kind) {
      'cancel_order' => LavkooButton(
          look: look,
          label: label,
          isQuiet: true,
          textColor: look.palette.error,
          borderColor: look.palette.error,
          onTap: () => showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => CancelOrderDialogWidget(orderId: _order.id),
          ),
        ),
      're_order' => LavkooButton(
          look: look,
          label: label,
          onTap: () => context
              .read<ReOrderController>()
              .reorder(orderId: _order.id.toString()),
        ),
      _ => LavkooButton(
          look: look,
          label: label,
          onTap: () => RouterHelper.getTrackingResultRoute(
              action: RouteAction.push, orderID: _order.id.toString()),
        ),
    };
  }
}

/// The way to a person, for what the page does not answer.
class OrderSupport extends StatelessWidget {
  const OrderSupport({super.key});

  @override
  Widget build(BuildContext context) => LavkooRow(
        icon: Icons.support_agent_rounded,
        title: getTranslated('contact_support', context)!,
        subtitle: getTranslated('having_trouble_or_can', context),
        onTap: () => RouterHelper.getSupportTicketRoute(),
      );
}
