import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';
import 'package:html/parser.dart' as htmlparser;
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:provider/provider.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:url_launcher/url_launcher.dart';

class HtmlAboutUsWidget extends StatelessWidget {
  final String htmlString;
  final String title;

  const HtmlAboutUsWidget({
    super.key,
    required this.htmlString,
    required this.title,
  });

  String _extractPlainText(String html) {
    var document = htmlparser.parse(html);
    return document.body?.text ?? html;
  }

  @override
  Widget build(BuildContext context) {
    final splashController =
    Provider.of<SplashController>(context, listen: false);
    final companyName =
        splashController.configModel?.companyName ?? AppConstants.appName;
    final companyPhone = splashController.configModel?.companyPhone ?? '';
    final companyEmail = splashController.configModel?.companyEmail ?? '';
    final websiteUrl = AppConstants.baseUrl;

    final descriptionText = _extractPlainText(htmlString);

    final palette = LavkooLook.of(context).palette;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
        child: Column(children: [
          LavkooBrand(height: 64, onDark: LavkooLook.of(context).isDark),
          const SizedBox(height: 14),
          Text(companyName,
              textAlign: TextAlign.center,
              style: tajawalBlack.copyWith(fontSize: 22, color: palette.text)),
        ]),
      ),
      if (descriptionText.trim().isNotEmpty)
        LavkooPanel(
          title: getTranslated('about_us', context),
          icon: Icons.auto_awesome_outlined,
          child: HtmlWidget(
            htmlString,
            onTapUrl: (String url) {
              return launchUrl(Uri.parse(url),
                  mode: LaunchMode.externalApplication);
            },
            textStyle: textRegular.copyWith(
                fontSize: 15, height: 1.8, color: palette.mutedText),
          ),
        ),
      const _Said(
          icon: Icons.track_changes_rounded,
          title: 'about_mission',
          words:
              'about_mission_words'),
      const _Said(
          icon: Icons.visibility_outlined,
          title: 'about_vision',
          words:
              'about_vision_words'),
      LavkooPanel(
        title: getTranslated('about_values', context),
        icon: Icons.favorite_outline_rounded,
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          for (final value in const <String>[
            'about_value_quality',
            'about_value_trust',
            'about_value_privacy',
            'about_value_speed',
            'about_value_customer',
          ])
            LavkooStatus(getTranslated(value, context)!, tone: LavkooTone.calm),
        ]),
      ),
      LavkooPanel(
        title: getTranslated('about_why_us', context),
        icon: Icons.compare_arrows_rounded,
        child: Table(children: [
          _pair(context, 'about_ours', 'about_others', isHead: true),
          _pair(context, 'about_ours_genuine',
              'about_others_genuine'),
          _pair(context, 'about_ours_support',
              'about_others_support'),
          _pair(context, 'about_ours_ease',
              'about_others_ease'),
          _pair(context, 'about_ours_delivery',
              'about_others_delivery'),
        ]),
      ),
      LavkooRows(title: getTranslated('contact_us', context), children: [
        if (companyPhone.isNotEmpty)
          LavkooRow(
              icon: Icons.phone_outlined,
              title: getTranslated('phone', context)!,
              subtitle: '\u2066$companyPhone\u2069',
              onTap: () => launchUrl(Uri.parse('tel:$companyPhone'))),
        if (companyEmail.isNotEmpty)
          LavkooRow(
              icon: Icons.mail_outline_rounded,
              title: getTranslated('email', context)!,
              subtitle: companyEmail,
              onTap: () => launchUrl(Uri.parse('mailto:$companyEmail'))),
        LavkooRow(
            icon: Icons.language_rounded,
            title: getTranslated('about_website', context)!,
            subtitle:
                websiteUrl.replaceAll('https://', '').replaceAll('http://', ''),
            onTap: () => launchUrl(Uri.parse(websiteUrl))),
      ]),
    ]);
  }

  TableRow _pair(BuildContext context, String ours, String theirs,
      {bool isHead = false}) {
    final palette = LavkooLook.of(context).palette;

    return TableRow(
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: palette.border))),
      children: [
        for (final (index, words) in <String>[ours, theirs].indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            child: Text(getTranslated(words, context)!,
                style: (isHead || index == 0 ? textBold : textRegular).copyWith(
                    fontSize: 14,
                    height: 1.6,
                    color: index == 0 ? palette.text : palette.mutedText)),
          ),
      ],
    );
  }
}

class _Said extends StatelessWidget {
  const _Said({required this.icon, required this.title, required this.words});

  final IconData icon;
  final String title;
  final String words;

  @override
  Widget build(BuildContext context) {
    return LavkooPanel(
      title: getTranslated(title, context),
      icon: icon,
      child: Text(getTranslated(words, context)!,
          style: textRegular.copyWith(
              fontSize: 15,
              height: 1.8,
              color: LavkooLook.of(context).palette.mutedText)),
    );
  }
}
