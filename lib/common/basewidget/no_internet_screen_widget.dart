import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_asset_image_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shops_answer.dart';

class NoInternetOrDataScreenWidget extends StatelessWidget {
  final bool isNoInternet;
  final Widget? child;
  final String? message;
  final String? icon;
  final bool icCart;
  final EdgeInsets? padding;
  final double? iconSize;
  const NoInternetOrDataScreenWidget(
      {super.key,
      required this.isNoInternet,
      this.child,
      this.message,
      this.icon,
      this.icCart = false,
      this.padding,
      this.iconSize = 75});

  /// Nothing is said to be missing while the shop does not answer: it may well be there.
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
      valueListenable: ShopsAnswer.trouble,
      builder: (context, trouble, _) =>
          _drawn(context, isNoInternet ? null : trouble));

  Widget _drawn(BuildContext context, String? trouble) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final size = iconSize ?? 75;

    return Padding(
      padding: padding ?? const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisAlignment: padding == null
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            Stack(alignment: Alignment.center, children: [
              Container(
                width: size * 2.3,
                height: size * 2.3,
                decoration: BoxDecoration(
                    color: palette.surfaceAlt.withValues(alpha: .55),
                    shape: BoxShape.circle),
              ),
              Container(
                padding: EdgeInsets.all(size * .4),
                decoration: BoxDecoration(
                    color: palette.surfaceAlt, shape: BoxShape.circle),
                child: CustomAssetImageWidget(
                    isNoInternet || trouble != null
                        ? Images.noInternet
                        : icon ?? Images.noData,
                    height: size,
                    width: size,
                    fit: BoxFit.cover),
              ),
            ]),
            const SizedBox(height: 20),
            if (isNoInternet)
              Text(getTranslated('OPPS', context)!,
                  textAlign: TextAlign.center,
                  style:
                      tajawalBlack.copyWith(fontSize: 24, color: palette.text)),
            Text(
                isNoInternet
                    ? getTranslated('no_internet_connection', context)!
                    : getTranslated(
                            trouble ?? message ?? 'no_data_found', context) ??
                        '',
                textAlign: TextAlign.center,
                style: textMedium.copyWith(
                    fontSize: 15,
                    height: 1.6,
                    color: isNoInternet ? palette.mutedText : palette.text)),
            const SizedBox(height: 20),
            if (isNoInternet)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 260),
                child: CustomButton(
                  buttonText: getTranslated('RETRY', context)!,
                  onTap: () async {
                    final results = await Connectivity().checkConnectivity();
                    if (results
                        .any((result) => result != ConnectivityResult.none)) {
                      RouterHelper.getDashboardRoute(
                          action: RouteAction.pushReplacement);
                    }
                  },
                ),
              ),
            if (icCart)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 260),
                child: CustomButton(
                  buttonText: getTranslated('continue_shopping', context)!,
                  onTap: () =>
                      RouterHelper.getDashboardRoute(action: RouteAction.push),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
