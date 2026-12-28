import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shops_answer.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_shake.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What a screen shows in place of what it has not: nothing was found, the shop does not answer, or
/// there is no connection.
class NoInternetOrDataScreenWidget extends StatelessWidget {
  final bool isNoInternet;
  final Widget? child;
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
      required this.isNoInternet,
      this.child,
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

  /// How many times larger an object is than the drawing it took the place of.
  static const double _grown = 2.3;

  /// Nothing is said to be missing while the shop does not answer: it may well be there.
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
      valueListenable: ShopsAnswer.trouble,
      builder: (context, trouble, _) =>
          _drawn(context, isNoInternet ? null : trouble));

  Widget _drawn(BuildContext context, String? trouble) {
    if (isNoInternet) return const _NoConnection();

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
        note: trouble == null && note != null
            ? getTranslated(note, context)
            : null,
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

/// The light has gone out: there is no connection. A try that finds none either says so.
class _NoConnection extends StatefulWidget {
  const _NoConnection();

  @override
  State<_NoConnection> createState() => _NoConnectionState();
}

class _NoConnectionState extends State<_NoConnection> {
  bool _isLooking = false;
  int _foundNone = 0;

  Future<void> _tryAgain() async {
    setState(() => _isLooking = true);
    final found = await Connectivity().checkConnectivity();
    if (found.any((one) => one != ConnectivityResult.none)) {
      RouterHelper.getDashboardRoute(action: RouteAction.pushReplacement);
      return;
    }
    if (!mounted) return;
    setState(() {
      _isLooking = false;
      _foundNone++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: LavkooStage(
          padding: const EdgeInsets.fromLTRB(22, 30, 22, 22),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Center(
                child: LavkooStill(LavkooScene.candleOut,
                    size: 190, hasHalo: false)),
            const SizedBox(height: 22),
            Text(getTranslated('no_internet_connection', context)!,
                style: tajawalBlack.copyWith(
                    fontSize: 25, height: 1.35, color: night.palette.text)),
            const SizedBox(height: 6),
            LavkooShake(
              refusals: _foundNone,
              child: Text(
                  getTranslated(
                      _foundNone > 0
                          ? 'still_no_connection'
                          : 'check_your_connection',
                      context)!,
                  style: textRegular.copyWith(
                      fontSize: 15.5,
                      height: 1.6,
                      color: night.garden.secondInk)),
            ),
            const SizedBox(height: 24),
            CustomButton(
                isLoading: _isLooking,
                buttonText: getTranslated('RETRY', context)!,
                onTap: _tryAgain),
          ]),
        ),
      ),
    );
  }
}
