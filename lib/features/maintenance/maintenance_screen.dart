import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_call_or_write.dart';
import 'package:syriapharmacy/common/page/lavkoo_notice.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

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
    final telephone =
        messages?.businessNumber == 1 ? configModel?.companyPhone : null;
    final email =
        messages?.businessEmail == 1 ? configModel?.companyEmail : null;
    final isReachable =
        LavkooCallOrWrite.isPossible(telephone: telephone, email: email);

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
        object: LavkooScene.hourglass,
        title: isSaid(messages?.maintenanceMessage)
            ? messages!.maintenanceMessage!
            : getTranslated('maintenance_title', context)!,
        note: isSaid(messages?.messageBody)
            ? messages!.messageBody!
            : getTranslated(
                isReachable ? 'maintenance_body' : 'back_soon', context)!,
        children: [
          if (isReachable) ...[
            Text(getTranslated('any_query_feel_free_to_call', context)!,
                style: tajawalHeavy.copyWith(
                    fontSize: 16,
                    color: LavkooLook.of(context).night.garden.sandBright)),
            const SizedBox(height: 14),
            LavkooCallOrWrite(telephone: telephone, email: email),
          ],
        ],
      ),
    );
  }
}
