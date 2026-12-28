import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

  static const double _above = 26;
  static const double _below = 20;

  /// Keeps a gate that has room to grow clear of the name over it.
  static double _airOver(double room) => math.min(16, room - GardenGate.height);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final room = MediaQuery.paddingOf(context);

    return DoorNight(
      child: _GateOverSheet(
        gateBeginsAt: room.top + DoorSign.height,
        viewport: MediaQuery.sizeOf(context).height,
        gate: LavkooStage(
          outline: const ScreenOutline(),
          padding: EdgeInsets.only(top: room.top),
          child: Column(children: [
            DoorSign(onBack: onBack, onClose: onClose),
            Expanded(
              child: LayoutBuilder(
                builder: (context, room) => Padding(
                  padding: EdgeInsets.only(top: _airOver(room.maxHeight)),
                  child: GardenGate(
                      opening: opening,
                      object: object,
                      high: room.maxHeight - _airOver(room.maxHeight)),
                ),
              ),
            ),
          ]),
        ),
        sheet: LavkooPane(
          kind: PaneKind.solid,
          isUnderLamp: true,
          outline: SheetOutline(look.stageCorners.topLeft.x),
          padding: EdgeInsets.fromLTRB(22, _above, 22, _below + room.bottom),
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
                        fontSize: 15, height: 1.6, color: palette.mutedText)),
              ],
              const SizedBox(height: 22),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// The gate with the sheet of the form drawn over its foot. A short form leaves the gate more of the screen, a long one the least it
/// needs, and the sheet always reaches the foot of the screen.
class _GateOverSheet extends MultiChildRenderObjectWidget {
  _GateOverSheet(
      {required this.gateBeginsAt,
      required this.viewport,
      required Widget gate,
      required Widget sheet})
      : super(children: [gate, sheet]);

  /// What stands over the gate itself.
  final double gateBeginsAt;
  final double viewport;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGateOverSheet(gateBeginsAt, viewport);

  @override
  void updateRenderObject(
          BuildContext context, _RenderGateOverSheet renderObject) =>
      renderObject.measure(gateBeginsAt, viewport);
}

class _SheetPlace extends ContainerBoxParentData<RenderBox> {}

class _RenderGateOverSheet extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SheetPlace>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SheetPlace> {
  _RenderGateOverSheet(this._gateBeginsAt, this._viewport);

  static const double _overlap = 26;
  static const double _highest = 350;

  double _gateBeginsAt;
  double _viewport;

  void measure(double gateBeginsAt, double viewport) {
    if (gateBeginsAt == _gateBeginsAt && viewport == _viewport) return;
    _gateBeginsAt = gateBeginsAt;
    _viewport = viewport;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SheetPlace) child.parentData = _SheetPlace();
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final gate = firstChild!;
    final sheet = lastChild!;
    final wide = BoxConstraints.tightFor(width: width);

    sheet.layout(wide, parentUsesSize: true);
    final left = _viewport - _gateBeginsAt - sheet.size.height + _overlap;
    final high = left.clamp(GardenGate.height, _highest);
    final head = _gateBeginsAt + high - _overlap;
    sheet.layout(wide.copyWith(minHeight: math.max(0, _viewport - head)),
        parentUsesSize: true);
    gate.layout(BoxConstraints.tight(Size(width, _gateBeginsAt + high)));

    (sheet.parentData! as _SheetPlace).offset = Offset(0, head);
    size = constraints.constrain(Size(width, head + sheet.size.height));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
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

/// Something agreed to, with the words that say what.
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
  Widget build(BuildContext context) => LavkooTick(
        label: label,
        isChosen: isOn,
        onTap: onTap,
        words: Text(label,
            style: textRegular.copyWith(
                fontSize: 15, color: LavkooLook.of(context).palette.text)),
      );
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
