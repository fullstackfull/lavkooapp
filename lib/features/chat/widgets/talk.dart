import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// One thing that was said. What the customer said stands at the end of the line in the colour of the shop, what was answered at its start.
/// Several in a row by the same one are drawn as one group.
class TalkBubble extends StatelessWidget {
  const TalkBubble(this.words,
      {super.key,
      required this.isMe,
      this.time,
      this.followsOwn = false,
      this.precedesOwn = false,
      this.onTap});

  final String words;
  final bool isMe;
  final String? time;

  /// The one above it and the one under it are by the same person.
  final bool followsOwn;
  final bool precedesOwn;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final wide = Radius.circular(look.shape.radiusCard.clamp(4, 20).toDouble());
    const near = Radius.circular(5);
    final corners = isMe
        ? BorderRadiusDirectional.only(
            topStart: wide,
            bottomStart: wide,
            topEnd: followsOwn ? near : wide,
            bottomEnd: precedesOwn ? near : wide)
        : BorderRadiusDirectional.only(
            topEnd: wide,
            bottomEnd: wide,
            topStart: followsOwn ? near : wide,
            bottomStart: precedesOwn ? near : wide);

    return ConstrainedBox(
      constraints:
          BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .74),
      child: DecoratedBox(
        decoration: BoxDecoration(
            borderRadius: corners,
            color: isMe ? palette.primary : palette.surface,
            border: isMe ? null : Border.all(color: palette.border)),
        child: InkWell(
          onTap: onTap,
          borderRadius: corners.resolve(Directionality.of(context)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(words,
                      style: textRegular.copyWith(
                          fontSize: 15,
                          height: 1.55,
                          color: isMe ? palette.onPrimary : palette.text)),
                  if (time != null)
                    Text(time!,
                        style: textRegular.copyWith(
                            fontSize: 12,
                            height: 1.7,
                            color: isMe
                                ? palette.onPrimary.withValues(alpha: .82)
                                : palette.mutedText)),
                ]),
          ),
        ),
      ),
    );
  }
}

/// Where the next thing is written: the field, what goes with it, and the button that sends it.
class TalkComposer extends StatelessWidget {
  const TalkComposer({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSend,
    required this.onAttach,
    this.onFace,
    this.isFaceOn = false,
    this.onFocus,
    this.isBusy = false,
    this.isShut = false,
    this.hasMore = false,
    this.above = const [],
    this.below,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final VoidCallback? onFace;
  final bool isFaceOn;
  final VoidCallback? onFocus;

  /// Something is on its way.
  final bool isBusy;

  /// Nothing can be written here now.
  final bool isShut;

  /// Something other than words waits to be sent.
  final bool hasMore;
  final List<Widget> above;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final corners =
        BorderRadius.circular(look.shape.radiusButton.clamp(4, 24).toDouble());

    return DecoratedBox(
      decoration: BoxDecoration(
          color: palette.surface,
          border: Border(top: BorderSide(color: palette.border))),
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ...above,
          Opacity(
            opacity: isShut ? .5 : 1,
            child: AbsorbPointer(
              absorbing: isBusy || isShut,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child:
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    child: Container(
                      constraints:
                          const BoxConstraints(minHeight: 50, maxHeight: 140),
                      decoration: BoxDecoration(
                          color: palette.surfaceAlt, borderRadius: corners),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (onFace != null)
                              IconButton(
                                  tooltip: 'Emoji',
                                  constraints: const BoxConstraints.tightFor(
                                      width: 46, height: 50),
                                  onPressed: onFace,
                                  icon: Icon(
                                      isFaceOn
                                          ? Icons.keyboard_alt_outlined
                                          : Icons.emoji_emotions_outlined,
                                      size: 22,
                                      color: isFaceOn
                                          ? palette.primary
                                          : palette.mutedText))
                            else
                              const SizedBox(width: 16),
                            Expanded(
                              child: TextField(
                                controller: controller,
                                minLines: 1,
                                maxLines: 5,
                                textInputAction: TextInputAction.newline,
                                onTap: onFocus,
                                style: textRegular.copyWith(
                                    fontSize: 15,
                                    height: 1.5,
                                    color: palette.text),
                                decoration: InputDecoration(
                                    isDense: true,
                                    filled: false,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    hintText: hint,
                                    hintStyle: textRegular.copyWith(
                                        fontSize: 15, color: palette.mutedText),
                                    contentPadding: const EdgeInsets.symmetric(
                                        vertical: 14)),
                              ),
                            ),
                            IconButton(
                                tooltip: getTranslated('attachment', context),
                                constraints: const BoxConstraints.tightFor(
                                    width: 48, height: 50),
                                onPressed: onAttach,
                                icon: Icon(Icons.attach_file_rounded,
                                    size: 22, color: palette.mutedText)),
                          ]),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ListenableBuilder(
                    listenable: controller,
                    builder: (context, _) {
                      final isReady =
                          hasMore || controller.text.trim().isNotEmpty;

                      return Semantics(
                        button: true,
                        label: getTranslated('send', context),
                        excludeSemantics: true,
                        child: AnimatedContainer(
                          duration: LavkooMotion.of(context).duration * .5,
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                              color: isReady
                                  ? palette.primary
                                  : palette.surfaceAlt,
                              borderRadius: corners),
                          child: InkWell(
                            borderRadius: corners,
                            onTap: onSend,
                            child: isBusy
                                ? Padding(
                                    padding: const EdgeInsets.all(15),
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2.4,
                                        color: isReady
                                            ? palette.onPrimary
                                            : palette.primary))
                                : Icon(Icons.send_rounded,
                                    size: 22,
                                    color: isReady
                                        ? palette.onPrimary
                                        : palette.mutedText),
                          ),
                        ),
                      );
                    },
                  ),
                ]),
              ),
            ),
          ),
          if (below != null) below!,
        ]),
      ),
    );
  }
}

/// A picture that will go with what is written, and what takes it away again.
class TalkPicture extends StatelessWidget {
  const TalkPicture(
      {super.key,
      required this.child,
      required this.onRemove,
      this.width = 76,
      this.height = 92});

  final Widget child;
  final VoidCallback onRemove;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Stack(children: [
        LavkooNiche(width: width, height: height, child: child),
        PositionedDirectional(
          top: 0,
          end: 0,
          child: LavkooPress(
            onTap: onRemove,
            outline: RoundOutline.all(22),
            label: getTranslated('delete', context),
            child: SizedBox.square(
              dimension: 44,
              child: Center(
                child: LavkooRoundPlate(
                  size: 28,
                  child: Icon(Icons.close_rounded,
                      size: 17, color: LavkooLook.of(context).palette.text),
                ),
              ),
            ),
          ),
        ),
      ]);
}
