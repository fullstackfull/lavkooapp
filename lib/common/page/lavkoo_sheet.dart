import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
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
    this.action,
    this.trailing,
    this.isScrolled = true,
  });

  final String? title;
  final String? note;

  /// A drawing over the title, for a question that is asked once in a while.
  final Widget? picture;
  final Widget child;

  /// Many things under each other in place of the [child]. Only what is seen of them is built.
  final List<Widget> rows;
  final Widget? action;
  final Widget? trailing;

  /// False for a child that scrolls by itself.
  final bool isScrolled;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final isCentred = picture != null;
    final head = [
      if (picture case final picture?) ...[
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
            if (trailing != null) trailing!,
          ]),
        ),
      if (note case final note?)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Text(note,
              textAlign: isCentred ? TextAlign.center : TextAlign.start,
              style: textRegular.copyWith(
                  fontSize: 14, height: 1.6, color: palette.mutedText)),
        ),
      if (title != null || note != null) const SizedBox(height: 14),
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .88),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(look.shape.radiusCard)),
          boxShadow: look.softShadow(1.4),
        ),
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
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(top: 12, bottom: 18),
                    decoration: BoxDecoration(
                        color: palette.border,
                        borderRadius: BorderRadius.circular(2)),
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
          onTap: onTap,
          borderRadius: look.innerCorners,
          child: AnimatedContainer(
            duration: LavkooMotion.of(context).duration * .6,
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isChosen ? palette.surfaceAlt : palette.surface,
              borderRadius: look.innerCorners,
              border: Border.all(
                  color: isChosen ? palette.primary : palette.border,
                  width: isChosen ? 1.6 : 1),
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
                              fontSize: 12.5,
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
              Icon(isChosen ? Icons.check_circle : Icons.circle_outlined,
                  size: 22, color: isChosen ? palette.primary : palette.border),
            ]),
          ),
        ),
      ),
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
    this.cancel,
    this.isDanger = false,
    this.isWorking = false,
  });

  final String title;
  final String? note;
  final Widget? picture;
  final String confirm;
  final VoidCallback? onConfirm;
  final String? cancel;
  final bool isDanger;
  final bool isWorking;

  @override
  Widget build(BuildContext context) => LavkooSheet(
        picture: picture,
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
      this.note});

  final String label;
  final bool isOn;
  final VoidCallback? onTap;
  final Widget? leading;

  /// A small line under the label, what it costs for instance.
  final Widget? note;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final corners = BorderRadius.circular(look.shape.radiusButton.clamp(0, 24));

    return Semantics(
      button: true,
      selected: isOn,
      child: InkWell(
        onTap: onTap,
        borderRadius: corners,
        child: AnimatedContainer(
          duration: LavkooMotion.of(context).duration * .5,
          constraints: const BoxConstraints(minHeight: 44, minWidth: 52),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
              color: isOn ? palette.primary : palette.surface,
              borderRadius: corners,
              border:
                  Border.all(color: isOn ? palette.primary : palette.border)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (leading case final leading?) ...[
              leading,
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(label,
                    style: textBold.copyWith(
                        fontSize: 13.5,
                        height: 1.3,
                        color: isOn ? palette.onPrimary : palette.text)),
                if (note case final note?)
                  DefaultTextStyle.merge(
                      style: textRegular.copyWith(
                          fontSize: 12,
                          height: 1.4,
                          color: isOn ? palette.onPrimary : palette.mutedText),
                      child: note),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
