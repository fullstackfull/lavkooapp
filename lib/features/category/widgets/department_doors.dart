import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/features/category/domain/models/department_place.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_follow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/light_on_the_floor.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The doors of a department on one floor: the whole of it first, then its parts. The one the reader has gone through is higher than the
/// rest, and its light falls on the floor before it.
class DepartmentDoors extends StatefulWidget {
  const DepartmentDoors(
      {super.key, required this.place, required this.onChoose});

  final DepartmentPlace place;
  final ValueChanged<Department> onChoose;

  @override
  State<DepartmentDoors> createState() => _DepartmentDoorsState();
}

class _DepartmentDoorsState extends State<DepartmentDoors> {
  final Map<int, GlobalKey> _doors = {};

  @override
  void initState() {
    super.initState();
    _bringTheOpenOneIn(isAtOnce: true);
  }

  @override
  void didUpdateWidget(DepartmentDoors old) {
    super.didUpdateWidget(old);
    if (old.place.here.id != widget.place.here.id) _bringTheOpenOneIn();
  }

  void _bringTheOpenOneIn({bool isAtOnce = false}) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final open = _doors[widget.place.here.id]?.currentContext;
        if (open == null || !open.mounted) return;
        final motion = LavkooMotion.of(open);
        Scrollable.of(open).position.ensureVisible(
              open.findRenderObject()!,
              alignment: .5,
              duration: isAtOnce || motion.distance == 0
                  ? Duration.zero
                  : motion.duration,
              curve: motion.curve,
            );
      });

  @override
  Widget build(BuildContext context) {
    final whole = widget.place.whole;
    final parts = widget.place.parts;
    if (whole == null || parts.isEmpty) return const SizedBox.shrink();
    final everything = getTranslated('all', context)!;
    final doors = [
      (whole, everything),
      for (final part in parts) (part, part.name),
    ];
    final isCounted = parts.any((part) => part.count != null);
    final lines = LavkooArch.highestOf(
        context, [for (final (_, name) in doors) name],
        style: DepartmentDoor.nameStyle,
        width: DepartmentDoor.narrow,
        maxLines: 2);

    return Stack(children: [
      Positioned(
        left: 0,
        right: 0,
        top: DepartmentDoor.high,
        child: ColoredBox(
          color: LavkooLook.of(context).garden.strongLine,
          child: const SizedBox(height: 1),
        ),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: LavkooPage.gutter),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (at, (one, name)) in doors.indexed)
            Padding(
              key: _doors.putIfAbsent(one.id, GlobalKey.new),
              padding: EdgeInsetsDirectional.only(start: at > 0 ? 14 : 0),
              child: DepartmentDoor(
                name: name,
                picture: one.picture,
                note: isCounted && one.count != null
                    ? countedWords(context, one.count!, 'items')
                    : null,
                nameHeight: lines,
                isOpen: one.id == widget.place.here.id,
                onTap: () => widget.onChoose(one),
              ),
            ),
        ]),
      ),
    ]);
  }
}

/// One door: the picture of what lies behind it, the light it throws on the floor while it is open, and its name under it.
class DepartmentDoor extends StatelessWidget {
  const DepartmentDoor({
    super.key,
    required this.name,
    required this.picture,
    this.note,
    required this.nameHeight,
    this.isOpen = false,
    this.isAjar = false,
    required this.onTap,
  });

  final String name;
  final String? picture;
  final String? note;
  final double nameHeight;
  final bool isOpen;

  /// Whether a little light falls out of it while nobody has gone through it.
  final bool isAjar;
  final VoidCallback onTap;

  static const double _ajar = .55;
  static const double narrow = 84;
  static const double wide = 124;
  static const double low = 108;
  static const double high = 164;

  static TextStyle get nameStyle =>
      textBold.copyWith(fontSize: 14, height: 1.35);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final garden = look.garden;
    final motion = LavkooMotion.of(context);

    return LavkooPress(
      onTap: onTap,
      isSelected: isAjar ? null : isOpen,
      outline: RoundOutline.all(22),
      gives: .97,
      label: note == null ? name : '$name, $note',
      child: LavkooFollow(
        to: isOpen ? 1 : 0,
        time: motion.distance > 0 ? motion.duration : Duration.zero,
        builder: (context, at, _) {
          final width = lerpDouble(narrow, wide, at)!;

          return SizedBox(
            width: width,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                height: isAjar ? low : high,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    width: width,
                    height: lerpDouble(low, high, at),
                    child: LavkooWindow(
                      outline: const DoorOutline(),
                      child: FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(
                          width: wide,
                          height: high,
                          child: LavkooPictureOrLetter(
                              name: name, picture: picture),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              LightOnTheFloor(strength: isAjar ? _ajar : at),
              SizedBox(
                height: nameHeight,
                child: OverflowBox(
                  maxWidth: isOpen ? wide : narrow,
                  alignment: Alignment.topCenter,
                  child: LavkooWholeWords(Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    strutStyle: exactLines(nameStyle),
                    style: nameStyle.copyWith(
                        color: isOpen ? garden.sandText : garden.secondInk),
                  )),
                ),
              ),
              if (note case final note?)
                Text(
                  note,
                  maxLines: 1,
                  style: textRegular.copyWith(
                      fontSize: 13, height: 1.4, color: look.palette.mutedText),
                ),
            ]),
          );
        },
      ),
    );
  }
}

/// A niche that stands on the floor, without a foot of its own.
class DoorOutline extends NicheOutline {
  const DoorOutline() : super(foot: 0);
}
