import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_receipt.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The label that will stand on the parcels: every line of it is written while the form under it is, and a line nobody has written yet
/// is a row of dots.
class AddressLabel extends StatelessWidget {
  const AddressLabel({
    super.key,
    required this.name,
    required this.street,
    required this.area,
    required this.phone,
    required this.places,
    required this.place,
    required this.onPlace,
  });

  final String name;
  final String street;
  final String area;
  final String phone;

  /// Home, work or another place: what each is drawn as and called.
  final List<({IconData icon, String name})> places;
  final int place;
  final ValueChanged<int> onPlace;

  @override
  Widget build(BuildContext context) => LavkooStage(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
        light: const StageLight(at: .7, floor: .62, spread: .6),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Stack(clipBehavior: Clip.none, children: [
            const PositionedDirectional(
                end: -10,
                top: -14,
                child:
                    LavkooStill(LavkooScene.parcel, size: 104, hasHalo: false)),
            Padding(
              padding: const EdgeInsets.only(top: 54),
              child: _Paper(
                  icon: places.isEmpty ? null : places[place].icon,
                  name: name,
                  street: street,
                  area: area,
                  phone: phone),
            ),
          ]),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final (index, kind) in places.indexed)
              Expanded(
                child: _Place(
                    icon: kind.icon,
                    name: kind.name,
                    isChosen: index == place,
                    onTap: () => onPlace(index)),
              ),
          ]),
        ]),
      );
}

class _Paper extends StatelessWidget {
  const _Paper(
      {required this.icon,
      required this.name,
      required this.street,
      required this.area,
      required this.phone});

  final IconData? icon;
  final String name;
  final String street;
  final String area;
  final String phone;

  @override
  Widget build(BuildContext context) {
    final ink = LavkooLook.of(context).garden.lampCardInk;
    final line = textMedium.copyWith(fontSize: 14, height: 1.5, color: ink);

    return LavkooPane(
      kind: PaneKind.lamp,
      outline: RoundOutline.all(14),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          if (icon case final icon?) Icon(icon, size: 21, color: ink),
          const SizedBox(width: 10),
          Expanded(
              child: _Written(name,
                  style: textBold.copyWith(
                      fontSize: 15, height: 1.4, color: ink))),
          const SizedBox(width: 10),
          const LavkooBrand(height: 20, onDark: false, isMonogram: true),
        ]),
        const SizedBox(height: 8),
        _Written(street,
            lines: 2,
            style:
                tajawalBlack.copyWith(fontSize: 21, height: 1.35, color: ink)),
        const SizedBox(height: 4),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(flex: 4, child: _Written(area, style: line)),
          const SizedBox(width: 14),
          Expanded(
              flex: 5,
              child: _Written(phone,
                  style: line, direction: TextDirection.ltr, isAtEnd: true)),
        ]),
      ]),
    );
  }
}

/// A line of the label.
class _Written extends StatelessWidget {
  const _Written(this.words,
      {required this.style,
      this.lines = 1,
      this.direction,
      this.isAtEnd = false});

  final String words;
  final TextStyle style;
  final int lines;
  final TextDirection? direction;
  final bool isAtEnd;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: LavkooMotion.of(context).duration * .6,
        layoutBuilder: (now, before) => Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [...before, if (now != null) now]),
        child: words.trim().isEmpty
            ? SizedBox(
                key: const ValueKey(false),
                height: MediaQuery.textScalerOf(context)
                    .scale(style.fontSize! * style.height!),
                child: const Align(
                    alignment: Alignment.bottomCenter, child: LavkooDots()))
            : SizedBox(
                key: const ValueKey(true),
                width: double.infinity,
                // A number is of no use without its end, so it is written smaller instead of cut.
                child: isAtEnd
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text(words.trim(),
                            textDirection: direction, style: style))
                    : Text(words.trim(),
                        maxLines: lines,
                        overflow: TextOverflow.ellipsis,
                        textDirection: direction,
                        style: style)),
      );
}

class _Place extends StatelessWidget {
  const _Place(
      {required this.icon,
      required this.name,
      required this.isChosen,
      required this.onTap});

  final IconData icon;
  final String name;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Semantics(
      button: true,
      selected: isChosen,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: look.innerCorners,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            LavkooRoundPlate(
                size: 46,
                isLit: isChosen,
                child: Icon(icon,
                    size: 22,
                    color:
                        isChosen ? look.garden.lampInk : look.garden.sandText)),
            const SizedBox(height: 7),
            Text(name,
                textAlign: TextAlign.center,
                style: (isChosen ? textBold : textRegular)
                    .copyWith(fontSize: 14, color: look.palette.text)),
          ]),
        ),
      ),
    );
  }
}
