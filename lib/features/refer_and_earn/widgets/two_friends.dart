import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_even_lines.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The customer in one niche, the friend who is still to come in the other, and between them two rings that close.
class TwoFriends extends StatelessWidget {
  const TwoFriends({super.key});

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;
    final customer = context.watch<ProfileController>().userInfoModel;
    final photo = customer?.imageFullUrl?.path ?? '';
    final name = (customer?.fName ?? '').trim();

    return LavkooStage(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 14),
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      light: const StageLight(at: .5, floor: .5, spread: .6, strength: 1),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _Friend(
            name: name.isEmpty ? getTranslated('you', context)! : name,
            child: photo.isNotEmpty
                ? CustomImageWidget(
                    image: photo,
                    width: _Friend.width,
                    height: _Friend.height,
                    fit: BoxFit.cover)
                : Center(
                    child: Text(name.isEmpty ? '' : name.characters.first,
                        style: tajawalBlack.copyWith(
                            fontSize: 40, color: night.garden.sandBright)),
                  ),
          ),
          const Expanded(
            child: SizedBox(
              height: _Friend.height,
              child: Center(
                  child: FittedBox(
                      child:
                          LavkooFilmStrip(LavkooFilm.ringsLink, height: 92))),
            ),
          ),
          _Friend(
            name: getTranslated('your_friend', context)!,
            child: Icon(Icons.add_rounded,
                size: 34, color: night.garden.sandBright),
          ),
        ]),
        const SizedBox(height: 20),
        LavkooEvenLines(Text(
            getTranslated('invite_friend_and_businesses', context)!,
            textAlign: TextAlign.center,
            style: tajawalBlack.copyWith(
                fontSize: 23, height: 1.35, color: night.palette.text))),
        const SizedBox(height: 6),
        LavkooEvenLines(Text(getTranslated('copy_your_code', context)!,
            textAlign: TextAlign.center,
            style: textRegular.copyWith(
                fontSize: 15, height: 1.65, color: night.palette.mutedText))),
      ]),
    );
  }
}

class _Friend extends StatelessWidget {
  const _Friend({required this.name, required this.child});

  final String name;
  final Widget child;

  static const double width = 92;
  static const double height = 116;
  static const NicheOutline _outline = NicheOutline(foot: 16);

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;

    return SizedBox(
      width: width,
      child: Column(children: [
        Container(
          width: width,
          height: height,
          decoration: PaneDecoration.of(night, outline: _outline),
          child: LavkooWindow(outline: _outline, child: child),
        ),
        const SizedBox(height: 8),
        Text(name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textBold.copyWith(
                fontSize: 14.5, height: 1.4, color: night.palette.text)),
      ]),
    );
  }
}
