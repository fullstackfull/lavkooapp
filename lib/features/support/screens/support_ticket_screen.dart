import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/features/support/widgets/support_ticket_widget.dart';
import 'package:syriapharmacy/features/support/widgets/support_ticket_type_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:provider/provider.dart';

class SupportTicketScreen extends StatefulWidget {
  const SupportTicketScreen({super.key});
  @override
  State<SupportTicketScreen> createState() => _SupportTicketScreenState();
}

class _SupportTicketScreenState extends State<SupportTicketScreen> {
  @override
  void initState() {
    if (Provider.of<AuthController>(context, listen: false).isLoggedIn()) {
      Provider.of<SupportTicketController>(context, listen: false)
          .getSupportTicketList();
      if (Provider.of<ProfileController>(context, listen: false)
              .userInfoModel ==
          null) {
        Provider.of<ProfileController>(context, listen: false)
            .getUserInfo(context);
      }
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final isKnown = context.read<AuthController>().isLoggedIn();
    final support = context.watch<SupportTicketController>();
    final tickets = support.supportTicketList;

    return LavkooPage(
      screen: 'shop-account',
      title: getTranslated('support_ticket', context) ?? '',
      onRefresh:
          isKnown ? () async => await support.getSupportTicketList() : null,
      bottom: isKnown
          ? LavkooActionBar(
              child: CustomButton(
                  buttonText: getTranslated('add_new_ticket', context),
                  onTap: () => showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => const SupportTicketTypeWidget())),
            )
          : null,
      slivers: [
        if (!isKnown)
          SliverFillRemaining(
            hasScrollBody: false,
            child: NotLoggedInWidget(
                fromPage: RouterHelper.supportTicketScreen,
                onLoginSuccess: () => RouterHelper.getSupportTicketRoute(
                    action: RouteAction.pushReplacement)),
          )
        else if (tickets == null)
          const SliverToBoxAdapter(child: LavkooSkeleton(count: 4, height: 104))
        else if (tickets.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: NoInternetOrDataScreenWidget(
                isNoInternet: false,
                icon: Images.noTicket,
                message: 'no_ticket_created'),
          )
        else
          SliverList.builder(
            itemCount: tickets.length,
            itemBuilder: (context, index) => SupportTicketWidget(
                    supportTicketModel: tickets[index], index: index)
                .animateListEntrance(index),
          ),
      ],
    );
  }
}
