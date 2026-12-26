import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/notification/widget/notification_item_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/notification/controllers/notification_controller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/basewidget/paginated_list_view_widget.dart';
import 'package:provider/provider.dart';

class NotificationScreen extends StatefulWidget {
  final bool fromNotification;
  const NotificationScreen({super.key, this.fromNotification = false});
  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  ScrollController scrollController = ScrollController();

  @override
  void initState() {
    if (widget.fromNotification) {
      Provider.of<SplashController>(context, listen: false)
          .initConfig(context, null, null)
          .then((value) {
        Provider.of<NotificationController>(Get.context!, listen: false)
            .getNotificationList(1);
      });
    }
    if (Provider.of<AuthController>(context, listen: false).isLoggedIn()) {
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
      onRefresh:
          isSignedIn ? () => notifications.getNotificationList(1) : null,
      slivers: [
        if (!isSignedIn)
          SliverFillRemaining(
            hasScrollBody: false,
            child: NotLoggedInWidget(
                fromPage: RouterHelper.notificationScreen,
                onLoginSuccess: () => RouterHelper.getNotificationRoute(
                    action: RouteAction.pushReplacement)),
          )
        else if (model == null)
          const SliverToBoxAdapter(child: LavkooSkeleton(count: 6, height: 84))
        else if (list?.isEmpty ?? true)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: NoInternetOrDataScreenWidget(
                isNoInternet: false,
                message: 'no_notification',
                icon: Images.noNotification),
          )
        else
          SliverToBoxAdapter(
            child: PaginatedListView(
              scrollController: scrollController,
              onPaginate: (offset) =>
                  notifications.getNotificationList(offset ?? 1),
              totalSize: model.totalSize,
              offset: model.offset,
              itemView: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, one) in list!.indexed)
                      NotificationItemWidget(
                          notificationItem: one, index: index),
                  ]),
            ),
          ),
      ],
    );
  }
}
