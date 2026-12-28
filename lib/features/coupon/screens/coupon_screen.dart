import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/coupon/controllers/coupon_controller.dart';
import 'package:syriapharmacy/features/coupon/domain/models/coupon_item_model.dart';
import 'package:syriapharmacy/features/coupon/widgets/coupon_item_widget.dart';
import 'package:syriapharmacy/features/coupon/widgets/free_delivery_ticket.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// The customer's tickets, by what they give: one for a first order lies in the light, those for free delivery stand side by side, and those
/// that take something off lie one under the other.
class CouponList extends StatefulWidget {
  const CouponList({super.key});

  @override
  State<CouponList> createState() => _CouponListState();
}

class _CouponListState extends State<CouponList> {
  @override
  void initState() {
    super.initState();
    if (!context.read<AuthController>().isLoggedIn()) return;
    context.read<CouponController>().getCouponList(context, 1);
    final profile = context.read<ProfileController>();
    if (profile.userInfoModel == null) profile.getUserInfo(context);
  }

  @override
  Widget build(BuildContext context) {
    final isSignedIn = context.read<AuthController>().isLoggedIn();
    context.watch<ProfileController>();
    final couponController = context.watch<CouponController>();
    final coupons = couponController.couponList;
    final mine = [
      for (final coupon in coupons ?? const <Coupons>[])
        if (CouponItemWidget.isFor(context, coupon)) coupon,
    ];

    return LavkooPage(
      screen: 'shop-account',
      title: getTranslated('coupons', context)!,
      onRefresh:
          isSignedIn ? () => couponController.getCouponList(context, 1) : null,
      slivers: [
        if (!isSignedIn)
          SliverFillRemaining(
            hasScrollBody: false,
            child: NotLoggedInWidget(
                fromPage: RouterHelper.couponListScreen,
                onLoginSuccess: () => RouterHelper.getCouponListScreenRoute(
                    action: RouteAction.pushReplacement)),
          )
        else if (coupons == null && couponController.areCouponsMissing)
          SliverFillRemaining(
              hasScrollBody: false,
              child: LavkooAskAgain(
                  onAsk: () => couponController.getCouponList(context, 1)))
        else if (coupons == null)
          const SliverToBoxAdapter(child: _TicketBones())
        else if (mine.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: LavkooEmpty(
                scene: LavkooScene.ticket,
                title: getTranslated('no_coupon_available', context)!,
                note: getTranslated('no_coupon_note', context)),
          )
        else
          ..._groups(context, mine),
      ],
    );
  }

  List<Widget> _groups(BuildContext context, List<Coupons> mine) {
    List<Coupons> those(bool Function(String? kind) are) => [
          for (final one in mine)
            if (are(one.couponType)) one
        ];
    final forTheFirst = those((kind) => kind == 'first_order');
    final forDelivery = those((kind) => kind == 'free_delivery');
    final forLess =
        those((kind) => kind != 'first_order' && kind != 'free_delivery');

    return [
      if (forTheFirst.isNotEmpty) ...[
        _heading(context, 'for_your_first_order'),
        SliverList.builder(
            itemCount: forTheFirst.length,
            itemBuilder: (context, index) => CouponItemWidget(
                coupons: forTheFirst[index], isInTheLight: index == 0)),
      ],
      if (forDelivery.isNotEmpty) ...[
        _heading(context, 'free_delivery'),
        SliverToBoxAdapter(child: _DeliveryTickets(forDelivery)),
      ],
      if (forLess.isNotEmpty) ...[
        _heading(context, 'off_your_order'),
        SliverList.builder(
            itemCount: forLess.length,
            itemBuilder: (context, index) =>
                CouponItemWidget(coupons: forLess[index])),
      ],
    ];
  }

  Widget _heading(BuildContext context, String key) => SliverToBoxAdapter(
        child: LavkooHeading(getTranslated(key, context)!,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 12)),
      );
}

class _DeliveryTickets extends StatelessWidget {
  const _DeliveryTickets(this.coupons);

  final List<Coupons> coupons;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (index, coupon) in coupons.indexed)
              Padding(
                padding: EdgeInsetsDirectional.only(start: index == 0 ? 0 : 12),
                child: FreeDeliveryTicket(coupon),
              ),
          ]),
        ),
      );
}

/// The tickets before the shop has answered.
class _TicketBones extends StatelessWidget {
  const _TicketBones();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Column(children: [
            for (var row = 0; row < 4; row++)
              const Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: LavkooBone(
                    height: 138, outline: TicketOutline(tearAt: .34)),
              ),
          ]),
        ),
      );
}
