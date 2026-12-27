import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

class BecomeMerchantScreen extends StatefulWidget {
  const BecomeMerchantScreen({super.key});

  @override
  State<BecomeMerchantScreen> createState() => _BecomeMerchantScreenState();
}

class _BecomeMerchantScreenState extends State<BecomeMerchantScreen> {
  Future<void> _launchAppOrStore({
    required BuildContext context,
    required String? appUrlScheme,
    required String? packageName,
    required String fallbackUrl,
  }) async {
    // Try launching custom scheme first (like syriavendor://)
    if (appUrlScheme != null && appUrlScheme.isNotEmpty) {
      final Uri schemeUri = Uri.parse(appUrlScheme);
      try {
        if (await canLaunchUrl(schemeUri)) {
          await launchUrl(schemeUri, mode: LaunchMode.externalApplication);
          return;
        }
      } catch (_) {}
    }

    // Try launching package name directly using Android Intent format
    if (packageName != null && packageName.isNotEmpty) {
      final Uri intentUri = Uri.parse(
        'intent:#Intent;package=$packageName;end',);
          // "intent://#Intent;package=$packageName;scheme=${appUrlScheme?.replaceAll('://', '') ?? 'syriavendor'};end");
      try {
        if (await canLaunchUrl(intentUri)) {
          await launchUrl(intentUri, mode: LaunchMode.externalApplication);
          return;
        }
      } catch (_) {}
    }

    // Fallback to store/web URL
    final Uri fallbackUri = Uri.parse(fallbackUrl);
    try {
      if (await canLaunchUrl(fallbackUri)) {
        await launchUrl(fallbackUri, mode: LaunchMode.externalApplication);
      } else {
        if (context.mounted) {
          showCustomSnackBar(
              getTranslated('could_not_launch_url', context) ??
                  'Could not launch URL',
              context);
        }
      }
    } catch (e) {
      if (context.mounted) {
        showCustomSnackBar(e.toString(), context);
      }
    }
  }

  Future<void> _openUrl(BuildContext context, String urlString) async {
    final Uri url = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (context.mounted) {
          showCustomSnackBar(
              getTranslated('could_not_launch_url', context) ??
                  'Could not launch URL',
              context);
        }
      }
    } catch (e) {
      if (context.mounted) {
        showCustomSnackBar(e.toString(), context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final splashController = Provider.of<SplashController>(context, listen: false);
    final config = splashController.configModel;

    const String websiteUrl =
        '${AppConstants.baseUrl}/vendor/auth/registration/index';
    final String androidUrl = config?.vendorAppVersionControl?.forAndroid?.link ??
        'https://play.google.com/store/apps/details?id=com.lavkoocosmeticsmanager.app';
    final String iosUrl = config?.vendorAppVersionControl?.forIos?.link ?? '';
    final String androidPackage = 'com.lavkoocosmeticsmanager.app';
    final String appScheme = 'lavkooseller://';


    return LavkooPage(
      title: getTranslated('becomeMerchant', context) ?? 'Become a Merchant',
      slivers: [
        SliverList.list(children: [
          LavkooPanel(
            color: palette.primary,
            padding: const EdgeInsets.all(24),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.storefront_rounded,
                      size: 40, color: palette.onPrimary),
                  const SizedBox(height: 16),
                  Text(
                      getTranslated('become_merchant_desc', context) ??
                          'Open your shop with us and sell beauty and pharmacy products on a platform made for the six Gulf countries.',
                      style: textMedium.copyWith(
                          fontSize: 17, height: 1.7, color: palette.onPrimary)),
                ]),
          ),
          LavkooPanel(
            title: isArabic ? 'لماذا تبيع معنا؟' : 'Why Sell With Us?',
            child: Column(children: [
              _Good(
                            
                            icon: Icons.trending_up_rounded,
                            title: Localizations.localeOf(context).languageCode == 'ar'
                                ? 'زيادة مبيعاتك'
                                : 'Boost Sales',
                            desc: Localizations.localeOf(context).languageCode == 'ar'
                                ? 'الوصول لآلاف العملاء يومياً'
                                : 'Reach thousands daily',
                          ),
_Good(
                            
                            icon: Icons.percent_rounded,
                            title: Localizations.localeOf(context).languageCode == 'ar'
                                ? 'عمولة منخفضة'
                                : 'Low Commission',
                            desc: Localizations.localeOf(context).languageCode == 'ar'
                                ? 'أعلى ربحية لمنتجاتك'
                                : 'Max profit margins',
                          ),
_Good(
                            
                            icon: Icons.dashboard_customize_rounded,
                            title: Localizations.localeOf(context).languageCode == 'ar'
                                ? 'لوحة تحكم ذكية'
                                : 'Smart Dashboard',
                            desc: Localizations.localeOf(context).languageCode == 'ar'
                                ? 'إدارة سهلة لمتجرك'
                                : 'Manage shop easily',
                          ),
_Good(
                            
                            icon: Icons.support_agent_rounded,
                            title: Localizations.localeOf(context).languageCode == 'ar'
                                ? 'دعم مستمر'
                                : '24/7 Support',
                            desc: Localizations.localeOf(context).languageCode == 'ar'
                                ? 'فريق دعم تقني وبشري'
                                : 'Help at every step',
                          ),
            ]),
          ),
          LavkooHeading(getTranslated('quick_links', context) ??
              (isArabic
                  ? 'طرق التسجيل والتحميل'
                  : 'Registration & Download')),
          _Way(
                        
                        icon: Icons.language_rounded,
                        title: getTranslated('register_website', context) ??
                            (Localizations.localeOf(context).languageCode == 'ar'
                                ? 'لوحة التحكم الإلكترونية'
                                : 'Vendor Web Dashboard'),
                        subtitle: websiteUrl,
                        description: Localizations.localeOf(context).languageCode == 'ar'
                            ? 'سجل كتاجر من خلال المتصفح لرفع المنتجات وإدارتها بالكامل.'
                            : 'Register as a merchant through your web browser to upload products.',
                        buttonText: getTranslated('visit_website', context) ??
                            (Localizations.localeOf(context).languageCode == 'ar'
                                ? 'فتح لوحة التحكم'
                                : 'Open Dashboard'),
                        onTap: () => _openUrl(context, websiteUrl),
                      ),
          if (androidUrl.isNotEmpty)
            _Way(
                          
                          icon: Icons.android_rounded,
                          title: getTranslated('vendor_app_android', context) ??
                              (Localizations.localeOf(context).languageCode == 'ar'
                                  ? 'تطبيق البائع للأندرويد'
                                  : 'Vendor App (Android)'),
                          subtitle: androidUrl,
                          description: Localizations.localeOf(context).languageCode == 'ar'
                              ? 'أدر متجرك، تابع الطلبات والعملاء مباشرة من هاتفك.'
                              : 'Manage orders, customers, and chat directly from your device.',
                          buttonText: Localizations.localeOf(context).languageCode == 'ar'
                              ? 'تحميل أو فتح التطبيق'
                              : 'Open or Download App',
                          onTap: () => _launchAppOrStore(
                            context: context,
                            appUrlScheme: appScheme,
                            packageName: androidPackage,
                            fallbackUrl: androidUrl,
                          ),
                        ),
          if (iosUrl.isNotEmpty)
            _Way(
                          
                          icon: Icons.apple_rounded,
                          title: getTranslated('vendor_app_ios', context) ??
                              (Localizations.localeOf(context).languageCode == 'ar'
                                  ? 'تطبيق البائع للـ iOS'
                                  : 'Vendor App (iOS)'),
                          subtitle: iosUrl,
                          description: Localizations.localeOf(context).languageCode == 'ar'
                              ? 'تطبيق مخصص لأجهزة الآيفون لإدارة متجرك بكفاءة وسهولة.'
                              : 'Exclusive iOS app to monitor and run your store on the go.',
                          buttonText: Localizations.localeOf(context).languageCode == 'ar'
                              ? 'تحميل أو فتح التطبيق'
                              : 'Open or Download App',
                          onTap: () => _launchAppOrStore(
                            context: context,
                            appUrlScheme: appScheme,
                            packageName: '',
                            fallbackUrl: iosUrl,
                          ),
                        ),
        ]),
      ],
    );
  }
}

/// A reason to sell here.
class _Good extends StatelessWidget {
  const _Good({required this.icon, required this.title, required this.desc});

  final IconData icon;
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        LavkooMark(icon: icon, size: 46),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: textBold.copyWith(fontSize: 15.5, color: palette.text)),
            Text(desc,
                style: textRegular.copyWith(
                    fontSize: 13.5, height: 1.6, color: palette.mutedText)),
          ]),
        ),
      ]),
    );
  }
}

/// One way to become a merchant: on the web, or with the app for one's phone.
class _Way extends StatelessWidget {
  const _Way({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.buttonText,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String description;
  final String buttonText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return LavkooPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          LavkooMark(icon: icon, size: 46),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: textBold.copyWith(
                          fontSize: 16, color: palette.text)),
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.ltr,
                      style: textRegular.copyWith(
                          fontSize: 12.5,
                          height: 1.6,
                          color: palette.mutedText)),
                ]),
          ),
        ]),
        const SizedBox(height: 12),
        Text(description,
            style: textRegular.copyWith(
                fontSize: 14, height: 1.7, color: palette.mutedText)),
        const SizedBox(height: 14),
        CustomButton(isBorder: true, buttonText: buttonText, onTap: onTap),
      ]),
    );
  }
}
