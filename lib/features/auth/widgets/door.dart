import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_brand.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Every page a customer passes on the way to their account: the shop's name on its own colour, and the form on a sheet that lies over it.
class Door extends StatelessWidget {
  const Door({
    super.key,
    required this.title,
    required this.child,
    this.note,
    this.picture,
    this.onBack,
    this.onClose,
  });

  final String title;
  final String? note;

  /// Stands in the place of the shop's name, on a page that is about something else.
  final Widget? picture;
  final Widget child;
  final VoidCallback? onBack;

  /// For a door that opened over the page the customer was on, and gives it back.
  final VoidCallback? onClose;

  static const double _overlap = 32;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final head = look.isDark ? palette.surfaceAlt : palette.primary;
    final isDarkHead =
        ThemeData.estimateBrightnessForColor(head) == Brightness.dark;
    final corner = Radius.circular(look.shape.radiusCard.clamp(12, 36) + 8);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            isDarkHead ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDarkHead ? Brightness.dark : Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: palette.background,
        body: LayoutBuilder(builder: (context, room) {
          return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: room.maxHeight),
              child: Column(children: [
                ColoredBox(
                  color: head,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding:
                          const EdgeInsets.fromLTRB(16, 12, 16, _overlap + 26),
                      child: Stack(alignment: Alignment.topCenter, children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 34),
                          child: Center(
                            heightFactor: 1,
                            child: picture ??
                                LavkooBrand(height: 62, onDark: isDarkHead),
                          ).animateSectionEntrance(index: 0),
                        ),
                        if (onBack != null)
                          Align(
                            alignment: AlignmentDirectional.topStart,
                            child: LavkooRoundButton(
                                icon: Icons.arrow_back_ios_new_rounded,
                                label: MaterialLocalizations.of(context)
                                    .backButtonTooltip,
                                onTap: onBack!),
                          ),
                        if (onClose != null)
                          Align(
                            alignment: AlignmentDirectional.topEnd,
                            child: LavkooRoundButton(
                                icon: Icons.close_rounded,
                                label: MaterialLocalizations.of(context)
                                    .closeButtonTooltip,
                                onTap: onClose!),
                          ),
                      ]),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -_overlap),
                  child: Center(
                    heightFactor: 1,
                    child: Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxWidth: 560),
                      decoration: BoxDecoration(
                        color: palette.background,
                        borderRadius: BorderRadius.only(
                            topLeft: corner, topRight: corner),
                      ),
                      padding: EdgeInsets.fromLTRB(22, 28, 22,
                          12 + MediaQuery.paddingOf(context).bottom),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(title,
                                style: tajawalBlack.copyWith(
                                    fontSize: 27,
                                    height: 1.3,
                                    color: palette.text)),
                          ),
                          if (note case final note? when note.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(note,
                                style: textRegular.copyWith(
                                    fontSize: 15,
                                    height: 1.6,
                                    color: palette.mutedText)),
                          ],
                          const SizedBox(height: 24),
                          child,
                        ],
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          );
        }),
      ),
    );
  }
}

/// A box to tick, with the words that say what for. The words tick it as well.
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
    final palette = look.palette;

    return MergeSemantics(
      child: Semantics(
        checked: isOn,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              AnimatedContainer(
                duration: LavkooMotion.of(context).duration,
                curve: LavkooMotion.of(context).curve,
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: isOn ? palette.primary : palette.surface,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                      color: isOn ? palette.primary : palette.mutedText,
                      width: 1.5),
                ),
                child: isOn
                    ? Icon(Icons.check_rounded,
                        size: 16, color: palette.onPrimary)
                    : null,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(label,
                    style: textRegular.copyWith(
                        fontSize: 14, color: palette.text)),
              ),
            ]),
          ),
        ),
      ),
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
            color: look.palette.error.withValues(alpha: .1),
            borderRadius: look.innerCorners),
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
