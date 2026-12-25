import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/chat/controllers/chat_controller.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:syriapharmacy/features/chat/widgets/chat_item_widget.dart';
import 'package:provider/provider.dart';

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

    chatController.setUserTypeIndex(context, 0, isUpdate: false);
    chatController.resetIsSearchComplete(isUpdate: false);

    isGuestMode =
        !Provider.of<AuthController>(context, listen: false).isLoggedIn();

    if (widget.fromNotification) {
      chatController.setUserTypeIndex(context, widget.initIndex,
          isUpdate: false);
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
            child: LavkooSegments(labels: [
              getTranslated('delivery-man', context)!,
              getTranslated('vendor', context)!,
            ], index: _whom, onSelect: _choose),
          ),
          if (talks == null)
            const SliverToBoxAdapter(
                child: LavkooSkeleton(count: 6, height: 76))
          else if (talks.chat?.isEmpty ?? true)
            SliverFillRemaining(
              hasScrollBody: false,
              child: NoInternetOrDataScreenWidget(
                  isNoInternet: false,
                  message:
                      _whom == 0 ? 'no_deliveryman_found' : 'no_vendor_found',
                  icon: _whom == 0
                      ? Images.deliverymanPlaceholder
                      : Images.sellerPlaceholder),
            )
          else
            SliverList.separated(
              itemCount: talks.chat!.length,
              separatorBuilder: (context, _) => Divider(
                  height: 1,
                  indent: 88,
                  endIndent: 16,
                  color: LavkooLook.of(context).palette.border),
              itemBuilder: (context, index) => ChatItemWidget(
                chat: talks.chat![index],
                chatProvider: chat,
                callBack: () => talks.chat![index].unseenMessageCount = 0,
              ).animateListEntrance(index),
            ),
        ],
      ],
    );
  }
}
