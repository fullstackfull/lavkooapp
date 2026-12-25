import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/utill/images.dart';

/// The three things the shop says to somebody who opens it for the first time. The picture fills the page over the words, and each page is
/// moved by a finger as well as by the button.
class OnBoardingScreen extends StatefulWidget {
  const OnBoardingScreen({super.key});

  @override
  State<OnBoardingScreen> createState() => _OnBoardingScreenState();
}

class _OnBoardingScreenState extends State<OnBoardingScreen> {
  final PageController _pages = PageController();
  int _page = 0;

  static const List<String> _pictures = <String>[
    Images.onBoarding1,
    Images.onBoarding2,
    Images.onBoarding3,
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _finish() {
          Provider.of<SplashController>(context, listen: false).disableIntro();
          Provider.of<AuthController>(context, listen: false).getGuestIdUrl();
          RouterHelper.getDashboardRoute(
              action: RouteAction.pushNamedAndRemoveUntil);
        }

  void _next() {
    if (_page == _pictures.length - 1) {
      _finish();
      return;
    }
    final motion = LavkooMotion.of(context);
    if (motion.duration == Duration.zero) {
      _pages.jumpToPage(_page + 1);
    } else {
      _pages.nextPage(duration: motion.duration * 1.6, curve: motion.curve);
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final motion = LavkooMotion.of(context);
    final isLast = _page == _pictures.length - 1;
    final words = <(String, String)>[
      (
        getTranslated('onboarding_title_1', context) ?? 'A World of Beauty',
        getTranslated('onboarding_subtitle_1', context) ??
            'Discover a wide selection of premium cosmetics and makeup from the world\'s top brands.'
      ),
      (
        getTranslated('onboarding_title_2', context) ?? 'Premium Skin Care',
        getTranslated('onboarding_subtitle_2', context) ??
            'Pamper your skin with natural and safe care products for a lasting glow and radiance.'
      ),
      (
        getTranslated('onboarding_title_3', context) ?? 'Fast & Safe Delivery',
        getTranslated('onboarding_subtitle_3', context) ??
            'Order whatever you need and we will deliver it to your doorstep quickly and safely.'
      ),
    ];

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
            child: Row(children: [
              LavkooBrand(height: 34, onDark: look.isDark),
              const Spacer(),
              TextButton(
                onPressed: _finish,
                child: Text(getTranslated('skip', context)!,
                    style: textBold.copyWith(
                        fontSize: 15, color: palette.mutedText)),
              ),
            ]),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pages,
              itemCount: _pictures.length,
              onPageChanged: (page) => setState(() => _page = page),
              itemBuilder: (context, index) => _OnePage(
                  picture: _pictures[index],
                  title: words[index].$1,
                  note: words[index].$2,
                  isShown: index == _page),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Row(children: [
              Semantics(
                label: '${_page + 1} / ${_pictures.length}',
                child: Row(children: [
                  for (var index = 0; index < _pictures.length; index++)
                    AnimatedContainer(
                      duration: motion.duration,
                      curve: motion.curve,
                      margin: const EdgeInsetsDirectional.only(end: 6),
                      width: index == _page ? 28 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                          color: index == _page
                              ? palette.accent
                              : palette.border,
                          borderRadius: BorderRadius.circular(8)),
                    ),
                ]),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: CustomButton(
                  buttonText: getTranslated(
                      isLast ? 'start_shopping' : 'next', context),
                  onTap: _next,
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _OnePage extends StatelessWidget {
  const _OnePage(
      {required this.picture,
      required this.title,
      required this.note,
      required this.isShown});

  final String picture;
  final String title;
  final String note;
  final bool isShown;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final motion = LavkooMotion.of(context);

    return LayoutBuilder(builder: (context, room) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: (room.maxHeight * .6).clamp(180, 520),
                decoration: BoxDecoration(
                    color: palette.surfaceAlt,
                    borderRadius: BorderRadius.circular(
                        look.shape.radiusCard.clamp(0, 36) * 1.3)),
                padding: const EdgeInsets.all(28),
                child: AnimatedScale(
                  duration: motion.duration * 2,
                  curve: motion.curve,
                  scale: isShown ? 1 : .92,
                  child: ExcludeSemantics(
                      child: Image.asset(picture, fit: BoxFit.contain)),
                ),
              ),
              const SizedBox(height: 26),
              Semantics(
                header: true,
                child: Text(title,
                    style: tajawalBlack.copyWith(
                        fontSize: 28, height: 1.3, color: palette.text)),
              ),
              const SizedBox(height: 10),
              Text(note,
                  style: textRegular.copyWith(
                      fontSize: 16, height: 1.7, color: palette.mutedText)),
              const SizedBox(height: 16),
            ]),
      );
    });
  }
}
