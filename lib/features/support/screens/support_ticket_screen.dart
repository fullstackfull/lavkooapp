import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/features/support/widgets/support_ticket_type_widget.dart';
import 'package:syriapharmacy/features/support/widgets/support_ticket_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

class SupportTicketScreen extends StatefulWidget {
  const SupportTicketScreen({super.key});
  @override
  State<SupportTicketScreen> createState() => _SupportTicketScreenState();
}

class _SupportTicketScreenState extends State<SupportTicketScreen> {
  @override
  void initState() {
    super.initState();
    if (!context.read<AuthController>().isLoggedIn()) return;
    context.read<SupportTicketController>().getSupportTicketList();
    final profile = context.read<ProfileController>();
    if (profile.userInfoModel == null) profile.getUserInfo(context);
  }

  void _askForHelp() => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SupportTicketTypeWidget());

  @override
  Widget build(BuildContext context) {
    final isKnown = context.read<AuthController>().isLoggedIn();
    final support = context.watch<SupportTicketController>();
    final requests = support.supportTicketList;

    return LavkooPage(
      screen: 'shop-account',
      title: getTranslated('support_ticket', context)!,
      onRefresh: isKnown ? support.getSupportTicketList : null,
      isEmpty: requests?.isEmpty ?? false,
      bottom: isKnown
          ? LavkooActionBar(
              child: CustomButton(
                  buttonText: getTranslated('add_new_ticket', context),
                  onTap: _askForHelp))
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
        else if (requests == null)
          SliverToBoxAdapter(
              child: support.couldNotRead
                  ? _Unread(onAgain: support.getSupportTicketList)
                  : const _RequestBones())
        else if (requests.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: LavkooEmpty(
                scene: LavkooScene.chat,
                title: getTranslated('no_ticket_created', context)!,
                note: getTranslated('no_ticket_note', context)),
          )
        else ...[
          if (requests.where((one) => one.status != 'close').toList()
              case final open when open.isNotEmpty) ...[
            _heading('the_requests_still_open'),
            SliverList.builder(
                itemCount: open.length,
                itemBuilder: (_, index) =>
                    SupportTicketWidget(supportTicketModel: open[index])),
          ],
          if (requests.where((one) => one.status == 'close').toList()
              case final closed when closed.isNotEmpty) ...[
            _heading('the_requests_closed'),
            SliverList.builder(
                itemCount: closed.length,
                itemBuilder: (_, index) => ClosedRequest(closed[index])),
          ],
        ],
      ],
    );
  }

  Widget _heading(String key) =>
      SliverToBoxAdapter(child: LavkooHeading(getTranslated(key, context)!));
}

/// In place of the requests when the shop did not answer.
class _Unread extends StatelessWidget {
  const _Unread({required this.onAgain});

  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) => LavkooEmpty(
      scene: LavkooScene.candleOut,
      title: getTranslated('could_not_be_read', context)!,
      action: CustomButton(
          buttonText: getTranslated('try_again', context), onTap: onAgain));
}

class _RequestBones extends StatelessWidget {
  const _RequestBones();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Column(children: [
          for (var one = 0; one < 2; one++)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: LavkooBone(
                  height: 236,
                  outline: RoundOutline(LavkooLook.of(context).cardCorners)),
            ),
        ]),
      );
}
