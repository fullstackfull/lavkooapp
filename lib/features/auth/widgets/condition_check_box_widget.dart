import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/business_pages_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:provider/provider.dart';

class ConditionCheckBox extends StatelessWidget {
  const ConditionCheckBox({super.key});

  @override
  Widget build(BuildContext context) {
    final SplashController splashController =
        Provider.of<SplashController>(context, listen: false);
    return Consumer<AuthController>(builder: (ctx, authController, _) {
      return Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
        DoorTick(
          isOn: authController.isAcceptTerms,
          onTap: () => authController.toggleTermsCheck(),
          label: getTranslated('i_agree_with_the', context)!.trim(),
        ),
        DoorWay(
          isAlone: true,
          go: getTranslated('terms_condition', context)!,
          onTap: () {
            final page = getPageBySlug(
                'terms-and-conditions', splashController.defaultBusinessPages);
            if (page != null) RouterHelper.getHtmlViewRoute(page: page);
          },
        ),
      ]);
    });
  }

  BusinessPageModel? getPageBySlug(
      String slug, List<BusinessPageModel>? pagesList) {
    BusinessPageModel? pageModel;
    if (pagesList != null && pagesList.isNotEmpty) {
      for (var page in pagesList) {
        if (page.slug == slug) {
          pageModel = page;
        }
      }
    }

    return pageModel;
  }
}

/// The same question on the page of the one-time code.
class ConditionCheckBoxTwoLine extends StatelessWidget {
  const ConditionCheckBoxTwoLine({super.key});

  @override
  Widget build(BuildContext context) => const ConditionCheckBox();
}
