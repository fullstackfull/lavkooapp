import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/more/widgets/faq_expansion_tile_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The questions customers ask, one answered at a time, and a way to the shop for whoever has another one.
class FaqScreen extends StatefulWidget {
  final String? title;
  const FaqScreen({super.key, required this.title});

  @override
  FaqScreenState createState() => FaqScreenState();
}

class FaqScreenState extends State<FaqScreen> {
  int? _open;

  @override
  Widget build(BuildContext context) {
    final asked =
        context.watch<SplashController>().configModel?.faq ?? const [];

    return LavkooPage(
      screen: 'shop-content',
      title: widget.title ?? getTranslated('faq', context)!,
      slivers: [
        if (asked.isNotEmpty)
          SliverList.builder(
            itemCount: asked.length,
            itemBuilder: (context, index) => FaqExpansionTileWidget(
                question: asked[index].question ?? '',
                answer: asked[index].answer ?? '',
                isOpen: _open == index,
                onTap: () =>
                    setState(() => _open = _open == index ? null : index)),
          ),
        const SliverToBoxAdapter(child: _AnotherQuestion()),
      ],
    );
  }
}

class _AnotherQuestion extends StatelessWidget {
  const _AnotherQuestion();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 36, 16, 24),
        child: Column(children: [
          const LavkooStill(LavkooScene.chat, size: 148),
          const SizedBox(height: 6),
          Text(getTranslated('no_answer_here', context)!,
              textAlign: TextAlign.center,
              style: tajawalBlack.copyWith(
                  fontSize: 21,
                  height: 1.4,
                  color: LavkooLook.of(context).palette.text)),
          const SizedBox(height: 16),
          CustomButton(
              isBorder: true,
              buttonText: getTranslated('contact_us', context),
              onTap: () => RouterHelper.getContactUsScreenRoute(
                  action: RouteAction.push)),
        ]),
      );
}
