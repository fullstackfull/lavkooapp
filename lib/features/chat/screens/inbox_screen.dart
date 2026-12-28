import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/features/chat/widgets/chat_item_widget.dart';
import 'package:syriapharmacy/features/chat/widgets/whom_to_talk_to.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

class InboxScreen extends StatefulWidget {
  final bool isBackButtonExist;
  final bool fromNotification;
  final bool fromDashboard;
  final int initIndex;
  const InboxScreen(
      {super.key,
      this.isBackButtonExist = true,
      this.fromNotification = false,
      this.initIndex = 0,
      this.fromDashboard = false});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  TextEditingController searchController = TextEditingController();

  /// Whom the customer talks to: 0 whoever brings the orders, 1 the shops.
  late int _whom = widget.initIndex;

  late bool isGuestMode;
  @override
  void initState() {
    final ChatController chatController =
        Provider.of<ChatController>(context, listen: false);

    chatController.setUserTypeIndex(context, _whom, isUpdate: false);
    chatController.resetIsSearchComplete(isUpdate: false);

    isGuestMode =
        !Provider.of<AuthController>(context, listen: false).isLoggedIn();

    if (widget.fromNotification) {
      chatController.getChatList(1, reload: false, userType: 0);
      chatController.getChatList(1, reload: false, userType: 1);
    }

    if (!isGuestMode && !widget.fromDashboard) {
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
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _choose(int index) {
    final chat = context.read<ChatController>();
    setState(() => _whom = index);
    if (chat.isActiveSuffixIcon) {
      chat.setUserTypeIndex(context, index, searchActive: true);
    } else {
      chat.setUserTypeIndex(context, index);
    }
  }

  void _search(String words) {
    if (words.trim().isEmpty) {
      searchController.clear();
      return;
    }
    context.read<ChatController>()
      ..searchChat(context, words.trim(), 0)
      ..searchChat(context, words.trim(), 1);
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatController>();
    final talks = _whom == 0
        ? (chat.isSearchComplete
            ? chat.searchDeliverymanChatModel
            : chat.deliverymanChatModel)
        : (chat.isSearchComplete ? chat.searchChatModel : chat.chatModel);

    return LavkooPage(
      title: getTranslated('inbox', context) ?? '',
      hasBack: !widget.fromDashboard,
      onBack: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          RouterHelper.getDashboardRoute(
              action: RouteAction.pushNamedAndRemoveUntil);
        }
      },
      onRefresh: isGuestMode
          ? null
          : () async {
              searchController.clear();
              await chat.getChatList(1, userType: _whom);
            },
      slivers: [
        if (isGuestMode)
          SliverFillRemaining(
            hasScrollBody: false,
            child: NotLoggedInWidget(
                message: getTranslated('to_communicate_with_vendors', context),
                fromPage: widget.fromDashboard
                    ? '${RouterHelper.dashboardScreen}?page=inbox'
                    : RouterHelper.inboxScreen,
                onLoginSuccess: !widget.fromDashboard
                    ? () => RouterHelper.getDashboardRoute(
                        action: RouteAction.pushReplacement)
                    : null),
          )
        else ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: LavkooSearchField(
                  controller: searchController,
                  hint: getTranslated('search', context) ?? '',
                  onSearch: _search,
                  onChanged: (words) => chat.showSuffixIcon(context, words),
                  onClear: () => chat.showSuffixIcon(context, '')),
            ),
          ),
          SliverToBoxAdapter(
              child: WhomToTalkTo(index: _whom, onChoose: _choose)),
          if (talks == null)
            const SliverToBoxAdapter(child: _TalkBones())
          else if (talks.chat?.isEmpty ?? true)
            SliverFillRemaining(
              hasScrollBody: false,
              child: LavkooEmpty(
                  scene: LavkooScene.chat,
                  title: getTranslated('no_talk_yet', context)!,
                  note: getTranslated(
                      _whom == 0 ? 'no_deliveryman_found' : 'no_vendor_found',
                      context)),
            )
          else
            SliverList.builder(
              itemCount: talks.chat!.length,
              itemBuilder: (context, index) => ChatItemWidget(
                chat: talks.chat![index],
                isShop: _whom != 0,
                onRead: () => talks.chat![index].unseenMessageCount = 0,
              ),
            ),
        ],
      ],
    );
  }
}

/// The talks before the shop has answered.
class _TalkBones extends StatelessWidget {
  const _TalkBones();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Column(children: [
          for (var row = 0; row < 5; row++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(children: [
                const LavkooBone(
                    width: 58, height: 58, outline: NicheOutline(foot: 29)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(children: [
                    LavkooBone.line(16, share: .5),
                    const SizedBox(height: 8),
                    LavkooBone.line(13, share: .85),
                  ]),
                ),
              ]),
            ),
        ]),
      );
}
