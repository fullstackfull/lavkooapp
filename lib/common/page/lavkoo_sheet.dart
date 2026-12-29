import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/crossed_out_text.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_even_lines.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A sheet that rises over a page to ask one thing: what it is, what there is to choose, and what is done with it. Its middle scrolls when it
/// is longer than the screen, and its action stays in reach.
class LavkooSheet extends StatelessWidget {
  const LavkooSheet({
    super.key,
    this.child = const SizedBox.shrink(),
    this.rows = const [],
    this.title,
    this.note,
    this.picture,
    this.photo,
    this.scene,
    this.action,
    this.trailing,
    this.isScrolled = true,
  });

  final String? title;
  final String? note;

  /// A drawing over the title, for a question that is asked once in a while.
  final Widget? picture;

  /// The photograph of the very thing that is asked about, in its niche.
  final String? photo;

  /// One of LAVKOO's own objects in its place.
  final LavkooScene? scene;
  final Widget child;

  /// Many things under each other in place of the [child]. Only what is seen of them is built.
  final List<Widget> rows;
  final Widget? action;
  final Widget? trailing;

  /// False for a child that scrolls by itself.
  final bool isScrolled;

  Widget _note(String words, ExperiencePalette palette,
      {required bool isCentred}) {
    final style = textRegular.copyWith(
        fontSize: 14, height: 1.6, color: palette.mutedText);
    return isCentred
        ? LavkooEvenLines(
            Text(words, textAlign: TextAlign.center, style: style))
        : Text(words, style: style);
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final isCentred = picture != null || photo != null || scene != null;
    final head = [
      if (scene case final scene?) ...[
        Center(child: LavkooStill(scene, size: 132, hasHalo: true)),
        const SizedBox(height: 8),
      ] else if (photo case final photo?) ...[
        Center(
          child: SizedBox(
            width: 92,
            height: 112,
            child: LavkooWindow(
              outline: const NicheOutline(foot: 14),
              child: CustomImageWidget(image: photo),
            ),
          ),
        ),
        const SizedBox(height: 14),
      ] else if (picture case final picture?) ...[
        Center(child: SizedBox.square(dimension: 56, child: picture)),
        const SizedBox(height: 14),
      ],
      if (title case final title?)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title,
                    textAlign: isCentred ? TextAlign.center : TextAlign.start,
                    style: tajawalBlack.copyWith(
                        fontSize: 20, height: 1.35, color: palette.text)),
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 10), trailing!],
          ]),
        ),
      if (note case final note?)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: _note(note, palette, isCentred: isCentred),
        ),
      if (title != null || note != null) const SizedBox(height: 14),
    ];

    return LavkooToTheEdge(
      color: look.palette.surface,
      child: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Container(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .88),
          decoration: PaneDecoration.of(look,
              kind: PaneKind.solid,
              isUnderLamp: true,
              outline: SheetOutline(
                  look.shape.radiusCard == 0 ? 0 : look.shape.radiusCard + 6)),
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.only(bottom: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      margin: const EdgeInsets.only(top: 12, bottom: 18),
                      decoration: BoxDecoration(
                          color: look.garden.strongLine,
                          borderRadius: BorderRadius.circular(3)),
                    ),
                  ),
                  if (!isScrolled && rows.isEmpty) ...head,
                  Flexible(
                      child: rows.isNotEmpty
                          ? ListView(
                              shrinkWrap: true,
                              padding: EdgeInsets.zero,
                              children: [...head, ...rows])
                          : isScrolled
                              ? SingleChildScrollView(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [...head, child]))
                              : child),
                  if (action case final action?)
                    Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                        child: action),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One of several things of which one is taken. The taken one is told by its frame, its mark and to a reader of the screen, not by colour alone.
class LavkooChoice extends StatelessWidget {
  const LavkooChoice({
    super.key,
    required this.title,
    required this.isChosen,
    required this.onTap,
    this.subtitle,
    this.leading,
    this.trailing,
    this.margin = const EdgeInsets.fromLTRB(16, 0, 16, 10),
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool isChosen;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Padding(
      padding: margin,
      child: Semantics(
        selected: isChosen,
        inMutuallyExclusiveGroup: true,
        button: true,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  if (!isChosen) LavkooTouch.selection();
                  onTap!();
                },
          borderRadius: look.innerCorners,
          child: AnimatedContainer(
            duration: LavkooMotion.of(context).duration * .6,
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isChosen ? look.garden.strongFill : look.garden.fill,
              borderRadius: look.innerCorners,
              border: Border.all(
                  color: isChosen ? look.garden.sand : look.garden.line,
                  width: isChosen ? 1.8 : 1),
            ),
            child: Row(children: [
              if (leading case final leading?) ...[
                leading,
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: textBold.copyWith(
                            fontSize: 15, height: 1.4, color: palette.text)),
                    if (subtitle case final subtitle? when subtitle.isNotEmpty)
                      Text(subtitle,
                          style: textRegular.copyWith(
                              fontSize: 13,
                              height: 1.5,
                              color: palette.mutedText)),
                  ],
                ),
              ),
              if (trailing case final trailing?) ...[
                const SizedBox(width: 10),
                trailing,
              ],
              const SizedBox(width: 10),
              _Taken(isChosen),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The mark at the end of a choice: a small lamp with a check where it is the taken one.
class _Taken extends StatelessWidget {
  const _Taken(this.isChosen);

  final bool isChosen;

  @override
  Widget build(BuildContext context) {
    final garden = LavkooLook.of(context).garden;

    return AnimatedContainer(
      duration: LavkooMotion.of(context).duration * .6,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: isChosen ? garden.lamp : null,
        border:
            isChosen ? null : Border.all(color: garden.strongLine, width: 1.5),
      ),
      child: isChosen
          ? Icon(Icons.check_rounded, size: 16, color: garden.lampInk)
          : null,
    );
  }
}

/// Asks before something that cannot be taken back, or takes the reader elsewhere: no on one side, the deed on the other.
class LavkooConfirm extends StatelessWidget {
  const LavkooConfirm({
    super.key,
    required this.title,
    required this.confirm,
    required this.onConfirm,
    this.note,
    this.picture,
    this.photo,
    this.scene,
    this.cancel,
    this.isDanger = false,
    this.isWorking = false,
  });

  final String title;
  final String? note;
  final Widget? picture;

  /// See [LavkooSheet.photo].
  final String? photo;
  final LavkooScene? scene;
  final String confirm;
  final VoidCallback? onConfirm;
  final String? cancel;
  final bool isDanger;
  final bool isWorking;

  @override
  Widget build(BuildContext context) => LavkooSheet(
        picture: picture,
        photo: photo,
        scene: scene,
        title: title,
        note: note,
        action: Row(children: [
          Expanded(
            child: CustomButton(
                isBorder: true,
                buttonText: cancel ?? getTranslated('cancel', context),
                onTap: () => Navigator.pop(context)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: CustomButton(
                backgroundColor:
                    isDanger ? LavkooLook.of(context).palette.error : null,
                isLoading: isWorking,
                buttonText: confirm,
                onTap: onConfirm),
          ),
        ]),
        child: const SizedBox.shrink(),
      );
}

/// A word that can be on or off among others: a kind, a source, a size.
class LavkooChip extends StatelessWidget {
  const LavkooChip(this.label,
      {super.key,
      required this.isOn,
      required this.onTap,
      this.leading,
      this.note,
      this.isGone = false});

  final String label;
  final bool isOn;

  /// Whether nothing is left of it. It can still be chosen, and is crossed out.
  final bool isGone;
  final VoidCallback? onTap;
  final Widget? leading;

  /// A small line under the label, what it costs for instance.
  final Widget? note;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final corners = BorderRadius.circular(look.shape.radiusButton.clamp(0, 24));

    final letters = textBold.copyWith(
        fontSize: 13.5,
        height: 1.3,
        color: isOn
            ? palette.background
            : isGone
                ? palette.mutedText
                : palette.text);

    return Semantics(
      button: true,
      selected: isOn,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                LavkooTouch.selection();
                onTap!();
              },
        borderRadius: corners,
        child: AnimatedContainer(
          duration: LavkooMotion.of(context).duration * .5,
          constraints: const BoxConstraints(minHeight: 44, minWidth: 52),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
              color: isOn ? palette.text : look.garden.fill,
              borderRadius: corners,
              border: Border.all(
                  color: isOn ? palette.text : look.garden.strongLine)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (leading case final leading?) ...[
              leading,
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Directionality(
                  textDirection: directionOf(label),
                  child: isGone
                      ? CrossedOutText(label, style: letters)
                      : Text(label, style: letters),
                ),
                if (note case final note?)
                  DefaultTextStyle.merge(
                      style: textRegular.copyWith(
                          fontSize: 13,
                          height: 1.4,
                          color: isOn ? palette.background : palette.mutedText),
                      child: note),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
