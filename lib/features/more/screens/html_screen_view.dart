import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/splash/domain/models/business_pages_model.dart';
import 'package:syriapharmacy/features/more/widgets/html_policy_widget.dart';
import 'package:syriapharmacy/features/more/widgets/html_about_us_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

class HtmlViewScreen extends StatelessWidget {
  final BusinessPageModel? page;
  const HtmlViewScreen({super.key, required this.page});
  @override
  Widget build(BuildContext context) {
    final page = this.page;
    final words = page?.description ?? '';
    final title = page?.title ?? '';

    return LavkooPage(
      screen: 'shop-content',
      title: title,
      slivers: [
        if (page?.slug == 'about-us')
          SliverToBoxAdapter(
              child: HtmlAboutUsWidget(htmlString: words, title: title))
        else if (words.trim().isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: LavkooEmpty(
                scene: LavkooScene.receipt,
                title: getTranslated('nothing_written_here', context)!),
          )
        else
          SliverToBoxAdapter(
              child: HtmlPolicyWidget(htmlString: words, title: title)),
      ],
    );
  }
}
