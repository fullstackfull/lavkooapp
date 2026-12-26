import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:url_launcher/url_launcher.dart';

class SpecificationScreen extends StatelessWidget {
  final String specification;
  const SpecificationScreen({super.key, required this.specification});

  @override
  Widget build(BuildContext context) => LavkooPage(
        title: getTranslated('specification', context) ?? '',
        slivers: [
          SliverToBoxAdapter(
            child: LavkooPanel(
              child: HtmlWidget(
                specification,
                textStyle: textRegular.copyWith(
                    fontSize: 15.5,
                    height: 1.85,
                    color: LavkooLook.of(context).palette.text),
                onTapUrl: (String url) => launchUrl(Uri.parse(url),
                    mode: LaunchMode.externalApplication),
              ),
            ),
          ),
        ],
      );
}
