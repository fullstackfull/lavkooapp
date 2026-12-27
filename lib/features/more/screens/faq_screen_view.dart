import 'package:flutter/material.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/features/more/widgets/faq_expansion_tile_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:provider/provider.dart';

class FaqScreen extends StatefulWidget {
  final String? title;
  const FaqScreen({super.key, required this.title});

  @override
  FaqScreenState createState() => FaqScreenState();
}

class FaqScreenState extends State<FaqScreen> {
  @override
  Widget build(BuildContext context) {
    final asked =
        context.watch<SplashController>().configModel?.faq ?? const [];

    return LavkooPage(
      screen: 'shop-content',
      title: widget.title ?? getTranslated('faq', context)!,
      slivers: [
        if (asked.isEmpty)
          const SliverFillRemaining(
              hasScrollBody: false,
              child: NoInternetOrDataScreenWidget(isNoInternet: false))
        else
          SliverList.builder(
            itemCount: asked.length,
            itemBuilder: (context, index) => FaqExpansionTileWidget(
                    index: index,
                    question: asked[index].question ?? '',
                    answer: asked[index].answer ?? '')
                .animateListEntrance(index),
          ),
      ],
    );
  }
}
