import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/splash/domain/models/business_pages_model.dart';
import 'package:syriapharmacy/features/more/widgets/html_policy_widget.dart';
import 'package:syriapharmacy/features/more/widgets/html_about_us_widget.dart';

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
        SliverToBoxAdapter(
          child: page?.slug == 'about-us'
              ? HtmlAboutUsWidget(htmlString: words, title: title)
              : HtmlPolicyWidget(htmlString: words, title: title),
        ),
      ],
    );
  }
}
