import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_follow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The shop's magazine, which the website draws in the same look. The app keeps to a slim head over it, whose lower edge fills with light
/// as a page of the magazine comes.
class MagazinePage extends StatelessWidget {
  const MagazinePage({
    super.key,
    required this.child,
    required this.come,
    required this.onBack,
    required this.onClose,
    required this.onAgain,
    this.isMissing = false,
  });

  final Widget child;

  /// How much of the page has come, from 0 to 1.
  final double come;
  final VoidCallback onBack;
  final VoidCallback onClose;
  final VoidCallback onAgain;

  /// Whether the page could not be read at all.
  final bool isMissing;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final words = MaterialLocalizations.of(context);

    return Scaffold(
      backgroundColor: look.palette.background,
      body: LavkooGround(
        child: SafeArea(
          bottom: false,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
              child: Row(children: [
                LavkooRoundButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    label: words.backButtonTooltip,
                    onTap: onBack),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(getTranslated('blog', context)!,
                        textAlign: TextAlign.center,
                        style: tajawalBlack.copyWith(
                            fontSize: 20, color: look.palette.text)),
                  ),
                ),
                LavkooRoundButton(
                    icon: Icons.close_rounded,
                    label: words.closeButtonTooltip,
                    onTap: onClose),
              ]),
            ),
            _Come(come),
            Expanded(
              child: isMissing
                  ? SingleChildScrollView(
                      child: LavkooEmpty(
                          scene: LavkooScene.candleOut,
                          title: getTranslated('could_not_be_read', context)!,
                          action: CustomButton(
                              buttonText: getTranslated('try_again', context),
                              onTap: onAgain)),
                    )
                  : child,
            ),
          ]),
        ),
      ),
    );
  }
}

/// The edge under the head: a hairline while nothing is on its way, and light from its beginning as far as the page has come.
class _Come extends StatelessWidget {
  const _Come(this.share);

  final double share;

  @override
  Widget build(BuildContext context) {
    final garden = LavkooLook.of(context).garden;
    final motion = LavkooMotion.of(context);

    return SizedBox(
      height: 3,
      child: Stack(alignment: AlignmentDirectional.centerStart, children: [
        Container(height: 1, color: garden.strongLine),
        if (share < 1)
          LavkooFollow(
            to: share,
            time: motion.distance > 0 ? motion.duration : Duration.zero,
            builder: (context, at, _) => FractionallySizedBox(
              widthFactor: at.clamp(0, 1),
              child: Container(height: 3, color: garden.sandBright),
            ),
          ),
      ]),
    );
  }
}
