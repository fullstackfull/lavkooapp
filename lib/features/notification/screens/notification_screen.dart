import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/notification/controllers/notification_controller.dart';
import 'package:syriapharmacy/features/notification/domain/models/notification_model.dart';
import 'package:syriapharmacy/features/notification/widget/notification_item_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// What the shop wrote: first what has not been opened yet, then the rest by its days.
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key, this.fromNotification = false});

  final bool fromNotification;

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final ScrollController scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    if (widget.fromNotification) {
      final notifications = context.read<NotificationController>();
      context
          .read<SplashController>()
          .initConfig(context, null, null)
          .then((_) => notifications.getNotificationList(1));
    }
    final profile = context.read<ProfileController>();
    if (context.read<AuthController>().isLoggedIn() &&
        profile.userInfoModel == null) {
      profile.getUserInfo(context);
    }
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSignedIn = context.read<AuthController>().isLoggedIn();
    final notifications = context.watch<NotificationController>();
    final model = notifications.notificationModel;
    final list = model?.notification;

    return LavkooPage(
      title: getTranslated('notification', context)!,
      controller: scrollController,
      onBack: () => Navigator.of(context).canPop()
          ? Navigator.of(context).pop()
          : RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement),
      onRefresh: isSignedIn ? () => notifications.getNotificationList(1) : null,
      slivers: [
        if (!isSignedIn)
          SliverFillRemaining(
            hasScrollBody: false,
            child: NotLoggedInWidget(
                fromPage: RouterHelper.notificationScreen,
                onLoginSuccess: () => RouterHelper.getNotificationRoute(
                    action: RouteAction.pushReplacement)),
          )
        else if (notifications.areMissing)
          SliverFillRemaining(
              hasScrollBody: false,
              child: LavkooAskAgain(
                  onAsk: () => notifications.getNotificationList(1)))
        else if (model == null)
          const SliverToBoxAdapter(child: _LetterBones())
        else if (list?.isEmpty ?? true)
          SliverFillRemaining(
            hasScrollBody: false,
            child: LavkooEmpty(
                scene: LavkooScene.bell,
                title: getTranslated('no_notification', context)!,
                note: getTranslated('no_notification_note', context)),
          )
        else
          LavkooPager(
            controller: scrollController,
            onPaginate: notifications.getNotificationList,
            totalSize: model.totalSize,
            offset: model.offset,
            sliver: SliverToBoxAdapter(child: _Letters(list!)),
          ),
      ],
    );
  }
}

class _Letters extends StatelessWidget {
  const _Letters(this.all);

  final List<NotificationItem> all;

  @override
  Widget build(BuildContext context) {
    final unread = [
      for (final one in all)
        if (one.seen == null) one
    ];
    final byDay = <String, List<NotificationItem>>{};
    for (final one in all.where((one) => one.seen != null)) {
      (byDay[DateConverter.getRelativeDateStatus(
              one.createdAt ?? '', context)] ??= [])
          .add(one);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (unread.isNotEmpty) ...[
        LavkooHeading(getTranslated('new_letters', context)!,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 12)),
        for (final one in unread) NotificationItemWidget(notificationItem: one),
      ],
      for (final MapEntry(key: day, value: letters) in byDay.entries) ...[
        LavkooHeading(day, padding: const EdgeInsets.fromLTRB(20, 18, 20, 4)),
        for (final one in letters)
          NotificationItemWidget(notificationItem: one),
      ],
    ]);
  }
}

/// The letters before the shop has answered.
class _LetterBones extends StatelessWidget {
  const _LetterBones();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Column(children: [
            for (var row = 0; row < 3; row++)
              Padding(
                padding: const EdgeInsets.only(bottom: 26),
                child: Row(children: [
                  const LavkooBone(
                      width: 88, height: 112, outline: NicheOutline()),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(children: [
                      LavkooBone.line(18, share: .8),
                      const SizedBox(height: 10),
                      LavkooBone.line(14),
                      const SizedBox(height: 8),
                      LavkooBone.line(14, share: .5),
                    ]),
                  ),
                ]),
              ),
          ]),
        ),
      );
}
