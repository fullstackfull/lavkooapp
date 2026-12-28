import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/more/widgets/your_window.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A window that is still empty, waiting for the shop of whoever reads this: how to open it, and why here.
class BecomeMerchantScreen extends StatefulWidget {
  const BecomeMerchantScreen({super.key});

  @override
  State<BecomeMerchantScreen> createState() => _BecomeMerchantScreenState();
}

class _BecomeMerchantScreenState extends State<BecomeMerchantScreen> {
  static const String _registration =
      '${AppConstants.baseUrl}/vendor/auth/registration/index';
  static const String _app = 'lavkooseller://';
  static const String _appOnAndroid =
      'intent:#Intent;package=com.lavkoocosmeticsmanager.app;end';
  static const String _androidStore =
      'https://play.google.com/store/apps/details?id=com.lavkoocosmeticsmanager.app';

  /// Opens the first of these links that this telephone knows what to do with.
  Future<void> _openOneOf(List<String> links) async {
    for (final link in links) {
      try {
        final address = Uri.parse(link);
        if (await canLaunchUrl(address)) {
          await launchUrl(address, mode: LaunchMode.externalApplication);
          return;
        }
      } catch (_) {
        // The next one may still open.
      }
    }
    if (!mounted) return;
    showCustomSnackBarWidget(
        getTranslated('could_not_launch_url', context), context,
        snackBarType: SnackBarType.error);
  }

  @override
  Widget build(BuildContext context) {
    final config =
        Provider.of<SplashController>(context, listen: false).configModel;
    final android =
        config?.vendorAppVersionControl?.forAndroid?.link ?? _androidStore;
    final ios = config?.vendorAppVersionControl?.forIos?.link ?? '';

    return LavkooPage(
      title: getTranslated('becomeMerchant', context)!,
      bottom: LavkooActionBar(
        child: CustomButton(
            buttonText: getTranslated('visit_website', context),
            onTap: () => _openOneOf(const [_registration])),
      ),
      slivers: [
        SliverList.list(children: [
          const YourWindow(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 26),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(getTranslated('become_merchant_desc', context)!,
                      style: tajawalHeavy.copyWith(
                          fontSize: 19,
                          height: 1.6,
                          color: LavkooLook.of(context).palette.text)),
                  const SizedBox(height: 4),
                  Text(getTranslated('register_website', context)!,
                      style: textRegular.copyWith(
                          fontSize: 15,
                          height: 1.6,
                          color: LavkooLook.of(context).palette.mutedText)),
                ]),
          ),
          for (final (object, name) in const [
            (LavkooScene.star, 'sell_seen'),
            (LavkooScene.receipt, 'sell_share'),
            (LavkooScene.lipstickChart, 'sell_manage'),
            (LavkooScene.chat, 'sell_help'),
          ])
            _Good(
                object: object,
                title: getTranslated(name, context)!,
                desc: getTranslated('${name}_note', context)!),
          if (android.isNotEmpty || ios.isNotEmpty) ...[
            LavkooHeading(getTranslated('quick_links', context)!,
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 12)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(children: [
                if (android.isNotEmpty)
                  Expanded(
                    child: _Way(
                      icon: Icons.android_rounded,
                      title: getTranslated('vendor_app_android', context)!,
                      onTap: () => _openOneOf([_app, _appOnAndroid, android]),
                    ),
                  ),
                if (android.isNotEmpty && ios.isNotEmpty)
                  const SizedBox(width: 12),
                if (ios.isNotEmpty)
                  Expanded(
                    child: _Way(
                      icon: Icons.apple_rounded,
                      title: getTranslated('vendor_app_ios', context)!,
                      onTap: () => _openOneOf([_app, ios]),
                    ),
                  ),
              ]),
            ),
          ],
        ]),
      ],
    );
  }
}

/// A reason to sell here.
class _Good extends StatelessWidget {
  const _Good({required this.object, required this.title, required this.desc});

  final LavkooScene object;
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Row(children: [
        LavkooStill(object, size: 72, hasHalo: false),
        const SizedBox(width: 18),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title,
                style: tajawalHeavy.copyWith(
                    fontSize: 17, height: 1.4, color: palette.text)),
            Text(desc,
                style: textRegular.copyWith(
                    fontSize: 15, height: 1.55, color: palette.mutedText)),
          ]),
        ),
      ]),
    );
  }
}

/// The app for sellers on one kind of telephone.
class _Way extends StatelessWidget {
  const _Way({required this.icon, required this.title, required this.onTap});

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooPane(
      kind: PaneKind.inset,
      outline: RoundOutline(look.innerCorners),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      label: title,
      onTap: onTap,
      child: Row(children: [
        Icon(icon, size: 30, color: look.garden.sandText),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title,
              style: tajawalHeavy.copyWith(
                  fontSize: 15.5, height: 1.35, color: look.palette.text)),
        ),
      ]),
    );
  }
}
