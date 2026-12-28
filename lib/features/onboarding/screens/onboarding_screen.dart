import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/onboarding/widgets/three_windows.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The three things the shop says to somebody who opens it for the first time: a wall at night with three windows, of which the one that
/// is looked at has the light in it. A finger moves the wall as well as the button does, and the words follow it.
class OnBoardingScreen extends StatefulWidget {
  const OnBoardingScreen({super.key});

  @override
  State<OnBoardingScreen> createState() => _OnBoardingScreenState();
}

class _OnBoardingScreenState extends State<OnBoardingScreen> {
  static const List<LavkooScene> _objects = [
    LavkooScene.bagFull,
    LavkooScene.bottleFull,
    LavkooScene.van,
  ];

  /// What is said of each of them, as keys of the language files.
  static const List<({String title, String note})> _sayings = [
    (title: 'onboarding_title_1', note: 'onboarding_subtitle_1'),
    (title: 'onboarding_title_2', note: 'onboarding_subtitle_2'),
    (title: 'onboarding_title_3', note: 'onboarding_subtitle_3'),
  ];

  final PageController _wall =
      PageController(viewportFraction: ThreeWindows.share);
  int _page = 0;

  @override
  void dispose() {
    _wall.dispose();
    super.dispose();
  }

  void _finish() {
    Provider.of<SplashController>(context, listen: false).disableIntro();
    Provider.of<AuthController>(context, listen: false).getGuestIdUrl();
    RouterHelper.getDashboardRoute(action: RouteAction.pushNamedAndRemoveUntil);
  }

  void _next() {
    if (_page == _objects.length - 1) {
      _finish();
      return;
    }
    final motion = LavkooMotion.of(context);
    if (motion.distance > 0) {
      _wall.nextPage(duration: motion.duration * 1.8, curve: motion.curve);
    } else {
      _wall.jumpToPage(_page + 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light
          .copyWith(statusBarColor: Colors.transparent),
      child: LavkooNight(
        child: LavkooToTheEdge(
          color: PaneDecoration.stageOf(night).colors.last,
          child: Scaffold(
            backgroundColor: night.palette.background,
            body: DecoratedBox(
              decoration:
                  BoxDecoration(gradient: PaneDecoration.stageOf(night)),
              child: SafeArea(
                child: Column(children: [
                  _head(night),
                  Expanded(
                    flex: 6,
                    child: ThreeWindows(
                        wall: _wall,
                        objects: _objects,
                        onPage: (page) => setState(() => _page = page)),
                  ),
                  Expanded(flex: 4, child: _words(night)),
                  _beads(night),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                    child: CustomButton(
                      buttonText: getTranslated(
                          _page == _objects.length - 1
                              ? 'start_shopping'
                              : 'next',
                          context),
                      onTap: _next,
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _head(LavkooLook night) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 8, 8),
        child: Row(children: [
          const LavkooBrand(height: 36, onDark: true),
          const Spacer(),
          LavkooPress(
            onTap: _finish,
            outline: RoundOutline.all(24),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Text(getTranslated('skip', context)!,
                  style: textBold.copyWith(
                      fontSize: 15, color: night.garden.secondInk)),
            ),
          ),
        ]),
      );

  /// What is said of each window; the one before goes out while the next one comes, as far as the wall has moved.
  Widget _words(LavkooLook night) => Semantics(
        label: '${_page + 1} / ${_objects.length}',
        child: Stack(fit: StackFit.expand, children: [
          for (var index = 0; index < _objects.length; index++)
            ListenableBuilder(
              listenable: _wall,
              builder: (context, words) {
                final away = _whereTheWallIs - index;
                return IgnorePointer(
                  ignoring: index != _page,
                  child: ExcludeSemantics(
                    excluding: index != _page,
                    child: Opacity(
                      opacity: (1 - 2 * away.abs()).clamp(0.0, 1.0),
                      child: FractionalTranslation(
                        translation: Offset(
                            away *
                                (Directionality.of(context) == TextDirection.rtl
                                    ? .3
                                    : -.3),
                            0),
                        child: words,
                      ),
                    ),
                  ),
                );
              },
              child: _said(night, _sayings[index]),
            ),
        ]),
      );

  /// Which of the windows is looked at.
  Widget _beads(LavkooLook night) => ListenableBuilder(
        listenable: _wall,
        builder: (context, _) =>
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var index = 0; index < _objects.length; index++)
            () {
              final light =
                  (1 - (_whereTheWallIs - index).abs()).clamp(0.0, 1.0);
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 8 + 20 * light,
                height: 8,
                decoration: BoxDecoration(
                    color: Color.lerp(night.garden.strongLine,
                        night.garden.sandBright, light),
                    borderRadius: BorderRadius.circular(4)),
              );
            }(),
        ]),
      );

  double get _whereTheWallIs =>
      _wall.hasClients && _wall.position.haveDimensions
          ? _wall.page ?? 0
          : _wall.initialPage.toDouble();

  Widget _said(LavkooLook night, ({String title, String note}) saying) =>
      SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 18, 28, 0),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Semantics(
            header: true,
            child: Text(getTranslated(saying.title, context)!,
                textAlign: TextAlign.center,
                style: tajawalBlack.copyWith(
                    fontSize: 29, height: 1.3, color: night.palette.text)),
          ),
          const SizedBox(height: 10),
          Text(getTranslated(saying.note, context)!,
              textAlign: TextAlign.center,
              style: textRegular.copyWith(
                  fontSize: 16.5, height: 1.65, color: night.garden.secondInk)),
        ]),
      );
}
