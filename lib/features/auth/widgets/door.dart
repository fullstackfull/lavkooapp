import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_tick.dart';
import 'package:syriapharmacy/theme/experience/garden_gate.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A page a customer passes on the way to their account: the night before the garden with its gate, and the form on a sheet the light
/// of the gate falls on.
class Door extends StatelessWidget {
  const Door({
    super.key,
    required this.title,
    required this.child,
    this.note,
    this.opening = 0,
    this.object,
    this.onBack,
    this.onClose,
  });

  final String title;
  final String? note;
  final Widget child;

  /// How much of what the page asks for is there; the gate stands open as far.
  final double opening;

  /// What stands before the gate, on a page that is about something else than coming in.
  final LavkooScene? object;
  final VoidCallback? onBack;

  /// For a door that opened over the page the customer was on, and gives it back.
  final VoidCallback? onClose;

  static const double _overlap = 26;
  static const double _above = 26;
  static const double _below = 20;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final room = MediaQuery.paddingOf(context);
    final head = room.top + DoorSign.height + GardenGate.height - _overlap;

    return DoorNight(
      child: Stack(children: [
        LavkooStage(
          outline: RoundOutline.all(0),
          padding: EdgeInsets.only(top: room.top),
          child: Column(children: [
            DoorSign(onBack: onBack, onClose: onClose),
            GardenGate(opening: opening, object: object),
          ]),
        ),
        Padding(
          padding: EdgeInsets.only(top: head),
          child: LavkooPane(
            kind: PaneKind.solid,
            isUnderLamp: true,
            outline: RoundOutline(
                BorderRadius.vertical(top: look.stageCorners.topLeft)),
            padding: EdgeInsets.fromLTRB(22, _above, 22, _below + room.bottom),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                  minHeight: math.max(
                      0,
                      MediaQuery.sizeOf(context).height -
                          head -
                          _above -
                          _below -
                          room.bottom)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title,
                        style: tajawalBlack.copyWith(
                            fontSize: 28, height: 1.3, color: palette.text)),
                  ),
                  if (note case final note? when note.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(note,
                        style: textRegular.copyWith(
                            fontSize: 15,
                            height: 1.6,
                            color: palette.mutedText)),
                  ],
                  const SizedBox(height: 22),
                  child,
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// The ground of every page before the gate: night at its head in both lights, and one length to scroll.
class DoorNight extends StatelessWidget {
  const DoorNight({super.key, required this.child, this.isNightBelow = false});

  final Widget child;

  /// Whether it is night down to the foot of the page as well, where otherwise the sheet with the form ends.
  final bool isNightBelow;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light
          .copyWith(statusBarColor: Colors.transparent),
      child: LavkooToTheEdge(
        color: isNightBelow
            ? PaneDecoration.stageOf(look).colors.last
            : look.palette.surface,
        child: Scaffold(
          backgroundColor: look.palette.background,
          body: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The shop's name over the gate, between the ways out.
class DoorSign extends StatelessWidget {
  const DoorSign({super.key, this.onBack, this.onClose});

  final VoidCallback? onBack;
  final VoidCallback? onClose;

  static const double height = 60;

  @override
  Widget build(BuildContext context) {
    final words = MaterialLocalizations.of(context);

    return Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Stack(alignment: Alignment.center, children: [
        const LavkooBrand(height: 36, onDark: true),
        if (onBack case final onBack?)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LavkooRoundButton(
                icon: Icons.arrow_back_ios_new_rounded,
                label: words.backButtonTooltip,
                onTap: onBack),
          ),
        if (onClose case final onClose?)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: LavkooRoundButton(
                icon: Icons.close_rounded,
                label: words.closeButtonTooltip,
                onTap: onClose),
          ),
      ]),
    );
  }
}

/// Something agreed to, with the words that say what. The words tick it as well.
class DoorTick extends StatelessWidget {
  const DoorTick(
      {super.key,
      required this.isOn,
      required this.onTap,
      required this.label});

  final bool isOn;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: look.innerCorners,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        LavkooTick(label: label, isChosen: isOn, onTap: onTap),
        Flexible(
          child: ExcludeSemantics(
            child: Text(label,
                style: textRegular.copyWith(
                    fontSize: 15, color: look.palette.text)),
          ),
        ),
        const SizedBox(width: 8),
      ]),
    );
  }
}

/// The word between two ways of doing the same thing.
class DoorOr extends StatelessWidget {
  const DoorOr(this.word, {super.key});

  final String word;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final line = Expanded(child: Divider(color: palette.border, height: 1));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(children: [
        line,
        Flexible(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(word,
                textAlign: TextAlign.center,
                style: textRegular.copyWith(
                    fontSize: 14, color: palette.mutedText)),
          ),
        ),
        line,
      ]),
    );
  }
}

/// Where else to go from here: what for, and the words that are touched.
class DoorWay extends StatelessWidget {
  const DoorWay(
      {super.key,
      this.before,
      required this.go,
      required this.onTap,
      this.isAlone = false});

  final String? before;
  final String go;
  final VoidCallback onTap;

  /// Stands beside something else instead of in a line of its own.
  final bool isAlone;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    final way = Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        if (before case final before?)
          Text(before,
              style:
                  textRegular.copyWith(fontSize: 15, color: palette.mutedText)),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            child: Text(go,
                style: textBold.copyWith(
                    fontSize: 15,
                    color: look.isDark ? palette.accent : palette.primary)),
          ),
        ),
      ],
    );
    return isAlone ? way : Center(child: way);
  }
}

/// A look round the shop without an account.
class DoorAsGuest extends StatelessWidget {
  const DoorAsGuest({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => DoorWay(
      before: getTranslated('continue_as', context),
      go: getTranslated('guest', context)!,
      onTap: onTap);
}

/// An account the customer has somewhere else, in the words and the mark of the one who keeps it.
class DoorElsewhere extends StatelessWidget {
  const DoorElsewhere(
      {super.key,
      required this.image,
      required this.label,
      this.onTap,
      this.tint});

  final String image;
  final String label;
  final Color? tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final corners = BorderRadius.circular(look.shape.radiusButton);

    return Material(
      color: look.palette.surface,
      shape: RoundedRectangleBorder(
          borderRadius: corners, side: BorderSide(color: look.palette.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Image.asset(image, height: 22, width: 22, color: tint),
              const SizedBox(width: 12),
              Flexible(
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: textBold.copyWith(
                        fontSize: 15, color: look.palette.text)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// What the shop answered when it did not let the customer in.
class DoorTrouble extends StatelessWidget {
  const DoorTrouble(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
            color: look.garden.backFill, borderRadius: look.innerCorners),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.error_outline_rounded,
                size: 20, color: look.palette.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(words,
                  style: textMedium.copyWith(
                      fontSize: 14, height: 1.5, color: look.palette.text)),
            ),
          ]),
        ),
      ),
    );
  }
}
