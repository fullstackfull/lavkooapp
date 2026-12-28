import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shops_answer.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/images.dart';

/// What a screen shows in place of what it has not: a niche in the garden wall, and in it under a lamp the object that stands for what
/// would be here. While the shop does not answer, or there is no connection, the lamp is out, and a candle that went out stands there.
class NoInternetOrDataScreenWidget extends StatelessWidget {
  final String? message;
  final String? icon;

  /// The word under [message], such as what fills this page.
  final String? note;

  /// The object that stands for it, on a page that names one itself.
  final LavkooScene? scene;

  /// The way on from a page that has nothing.
  final Widget? action;
  final bool icCart;
  final EdgeInsets? padding;
  final double? iconSize;
  const NoInternetOrDataScreenWidget(
      {super.key,
      this.message,
      this.icon,
      this.note,
      this.scene,
      this.action,
      this.icCart = false,
      this.padding,
      this.iconSize = 75});

  /// The object of LAVKOO that stands for what a screen names by its older drawing.
  static const Map<String, LavkooScene> _sceneOf = {
    Images.emptyCart: LavkooScene.bagEmpty,
    Images.noAddress: LavkooScene.pin,
    Images.noCoupon: LavkooScene.ticket,
    Images.noInbox: LavkooScene.chat,
    Images.noNotification: LavkooScene.bell,
    Images.noOffer: LavkooScene.megaphone,
    Images.noOrder: LavkooScene.receipt,
    Images.noProduct: LavkooScene.shelf,
    Images.noTicket: LavkooScene.chat,
    Images.noTransactionIcon: LavkooScene.card,
    Images.noWishlist: LavkooScene.heart,
  };

  /// What a customer can do about what stands in the way.
  static const Map<String, String> _wayOutOf = {
    'no_internet_connection': 'check_your_connection',
  };

  /// How many times larger an object is than the drawing it took the place of.
  static const double _grown = 2.3;

  /// Nothing is said to be missing while the shop does not answer: it may well be there.
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
      valueListenable: ShopsAnswer.trouble,
      builder: (context, trouble, _) => _drawn(context, trouble));

  Widget _drawn(BuildContext context, String? trouble) {
    return Align(
      alignment: padding == null ? Alignment.center : Alignment.topCenter,
      child: LavkooEmpty(
        padding: padding ?? const EdgeInsets.all(24),
        size: (iconSize ?? 75) * _grown,
        scene: trouble != null
            ? LavkooScene.candleOut
            : scene ?? _sceneOf[icon] ?? LavkooScene.searchNone,
        title:
            getTranslated(trouble ?? message ?? 'no_data_found', context) ?? '',
        note: switch (trouble == null ? note : _wayOutOf[trouble]) {
          final note? => getTranslated(note, context),
          _ => null,
        },
        place: (object) => _Niche(
            size: (iconSize ?? 75) * _grown,
            isLit: trouble == null,
            child: object),
        action: trouble == null ? _action(context) : null,
      ),
    );
  }

  Widget? _action(BuildContext context) => icCart
      ? CustomButton(
          buttonText: getTranslated('continue_shopping', context)!,
          onTap: () => RouterHelper.getDashboardRoute(action: RouteAction.push),
        )
      : action;
}

/// The niche the object stands in. Its lamp comes on as the page is opened, and again when the shop answers.
class _Niche extends StatelessWidget {
  const _Niche({required this.size, required this.isLit, required this.child});

  /// How large the object is.
  final double size;
  final bool isLit;
  final Widget child;

  static const double _floor = .86;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final motion = LavkooMotion.of(context);

    return DecoratedBox(
      decoration: PaneDecoration.of(look,
          kind: PaneKind.stage, outline: const NicheOutline(foot: 22)),
      child: ClipPath(
        clipper: OutlineClipper(
            const NicheOutline(foot: 22), Directionality.of(context)),
        child: SizedBox(
          width: size * 1.3,
          height: size * 1.42,
          child: Stack(alignment: Alignment.bottomCenter, children: [
            Positioned.fill(
              child: TweenAnimationBuilder<double>(
                tween: Tween(
                    begin: motion.moves(MotionFeature.reveal) ? 0 : null,
                    end: isLit ? 1 : 0),
                duration: motion.time(MotionFeature.reveal, 1.6),
                curve: Curves.easeOut,
                builder: (context, lit, _) => LavkooStageLight(
                    light:
                        StageLight(floor: _floor, spread: .9, strength: lit)),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: size * 1.42 * (1 - _floor) - 14),
              child: child,
            ),
          ]),
        ),
      ),
    );
  }
}
