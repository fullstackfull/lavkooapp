import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_notice.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    WidgetsBinding.instance.addObserver(this);

    super.initState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final SplashController splashController =
          Provider.of<SplashController>(context, listen: false);
      splashController.initConfig(context, null, null).then((bool isSuccess) {
        if (isSuccess) {
          final config = splashController.configModel!;
          if (config.maintenanceModeData?.maintenanceStatus == 0) {
            RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement);
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ConfigModel? configModel =
        Provider.of<SplashController>(context).configModel;
    final messages = configModel?.maintenanceModeData?.maintenanceMessages;
    bool isSaid(String? words) => words?.trim().isNotEmpty ?? false;

    Provider.of<SplashController>(context, listen: false)
        .setMaintenanceContext(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        Provider.of<SplashController>(context, listen: false)
            .removeMaintenanceContext();
        return;
      },
      child: LavkooNotice(
        picture: LavkooScene.hourglass.asset,
        title: isSaid(messages?.maintenanceMessage)
            ? messages!.maintenanceMessage!
            : getTranslated('maintenance_title', context)!,
        note: isSaid(messages?.messageBody)
            ? messages!.messageBody!
            : getTranslated('maintenance_body', context)!,
        children: [
          if (messages?.businessEmail == 1 || messages?.businessNumber == 1)
            LavkooRows(
                title: getTranslated('any_query_feel_free_to_call', context)!,
                margin: EdgeInsets.zero,
                children: [
                  if (messages?.businessNumber == 1)
                    LavkooRow(
                        icon: Icons.phone_outlined,
                        title: '\u2066${configModel?.companyPhone ?? ''}\u2069',
                        onTap: () => launchUrl(
                            Uri.parse('tel:${configModel!.companyPhone}'),
                            mode: LaunchMode.externalApplication)),
                  if (messages?.businessEmail == 1)
                    LavkooRow(
                        icon: Icons.mail_outline_rounded,
                        title: configModel?.companyEmail ?? '',
                        onTap: () => launchUrl(
                            Uri.parse('mailto:${configModel!.companyEmail}'),
                            mode: LaunchMode.externalApplication)),
                ]),
        ],
      ),
    );
  }
}
