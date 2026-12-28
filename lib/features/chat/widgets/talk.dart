import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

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
    const wide = Radius.circular(20);
    const near = Radius.circular(6);
    final night = look.night;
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
            gradient: isMe ? PaneDecoration.stageOf(night) : null,
            color: isMe ? null : palette.surface,
            border:
                Border.all(color: isMe ? night.garden.line : look.garden.line)),
        child: InkWell(
          onTap: onTap,
          borderRadius: corners.resolve(Directionality.of(context)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(words,
                      textDirection: directionOf(words),
                      style: textMedium.copyWith(
                          fontSize: 15.5,
                          height: 1.55,
                          color: isMe ? night.palette.text : palette.text)),
                  if (time != null)
                    Text(time!,
                        style: textRegular.copyWith(
                            fontSize: 13,
                            height: 1.7,
                            color: isMe
                                ? night.garden.secondInk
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

    return LavkooToTheEdge(
      color: look.palette.surface,
      child: DecoratedBox(
        decoration: PaneDecoration.of(look,
            kind: PaneKind.solid,
            outline: RoundOutline(
                BorderRadius.vertical(top: look.stageCorners.topLeft))),
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ...above,
            Opacity(
              opacity: isShut ? .5 : 1,
              child: AbsorbPointer(
                absorbing: isBusy || isShut,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(child: _field(context, look)),
                        const SizedBox(width: 8),
                        _SendButton(
                            controller: controller,
                            hasMore: hasMore,
                            isBusy: isBusy,
                            onSend: onSend),
                      ]),
                ),
              ),
            ),
            if (below != null) below!,
          ]),
        ),
      ),
    );
  }

  Widget _field(BuildContext context, LavkooLook look) {
    final palette = look.palette;
    final words =
        textMedium.copyWith(fontSize: 15.5, height: 1.5, color: palette.text);

    return Container(
      constraints: const BoxConstraints(minHeight: 52, maxHeight: 140),
      decoration: BoxDecoration(
          color: look.garden.fill, borderRadius: BorderRadius.circular(26)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        if (onFace != null)
          _InField(
              icon: isFaceOn
                  ? Icons.keyboard_alt_outlined
                  : Icons.emoji_emotions_outlined,
              label: getTranslated('emoji', context)!,
              isOn: isFaceOn,
              onTap: onFace!)
        else
          const SizedBox(width: 18),
        Expanded(
          child: TextField(
            controller: controller,
            minLines: 1,
            maxLines: 5,
            textInputAction: TextInputAction.newline,
            onTap: onFocus,
            style: words,
            decoration: InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: hint,
                hintStyle: words.copyWith(color: palette.mutedText),
                contentPadding: const EdgeInsets.symmetric(vertical: 14)),
          ),
        ),
        _InField(
            icon: Icons.attach_file_rounded,
            label: getTranslated('attachment', context)!,
            onTap: onAttach),
      ]),
    );
  }
}

/// A small way beside the words that are being written.
class _InField extends StatelessWidget {
  const _InField(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.isOn = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isOn;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooPress(
      onTap: onTap,
      label: label,
      outline: RoundOutline.all(26),
      child: SizedBox(
        width: 48,
        height: 52,
        child: Icon(icon,
            size: 22,
            color: isOn ? look.garden.sandText : look.garden.secondInk),
      ),
    );
  }
}

/// Lights up as soon as there is something to send.
class _SendButton extends StatelessWidget {
  const _SendButton(
      {required this.controller,
      required this.hasMore,
      required this.isBusy,
      required this.onSend});

  final TextEditingController controller;
  final bool hasMore;
  final bool isBusy;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => LavkooRoundGlass(
          size: 48,
          isLit: hasMore || controller.text.trim().isNotEmpty,
          label: getTranslated('send', context)!,
          onTap: onSend,
          icon: isBusy ? null : Icons.send_rounded,
          child: isBusy ? const LavkooRings(width: 26) : null,
        ),
      );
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
