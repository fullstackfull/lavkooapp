import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';

/// Less and more of what is already in the basket, each side of the count, which rolls to what the
/// server said.
class LavkooStepper extends StatelessWidget {
  const LavkooStepper({
    super.key,
    required this.look,
    required this.quantity,
    required this.isRemoving,
    required this.isBusy,
    required this.onLess,
    required this.onMore,
    this.onWrite,
    this.isOverPhoto = false,
  });

  final LavkooLook look;
  final int quantity;

  /// The next step down takes the product out of the basket.
  final bool isRemoving;

  /// The server is being asked: the count stays the one it last confirmed.
  final bool isBusy;

  /// Null where there is no less, or no more, of it.
  final VoidCallback? onLess;
  final VoidCallback? onMore;

  /// Is given a count that was typed: a tap on the count lets it be written.
  final ValueChanged<int>? onWrite;

  /// Whether it lies on a picture, on a plate of its own like every button there.
  final bool isOverPhoto;

  static const double height = 48;
  static const double _plate = 44;

  @override
  Widget build(BuildContext context) {
    final palette = look.palette;
    final garden = look.garden;
    final words = getTranslated('quantity', context) ?? '';
    final count =
        LavkooRoll(quantity, style: look.figure(17, color: palette.text));

    return SizedBox(
      height: height,
      child: Stack(alignment: Alignment.center, children: [
        Container(
          height: _plate,
          decoration: BoxDecoration(
            color: isOverPhoto
                ? look.isDark
                    ? const Color(0xB3041A12)
                    : const Color(0xE6FFFFFF)
                : garden.fill,
            borderRadius: BorderRadius.circular(
                look.shape.radiusButton.clamp(0, _plate / 2)),
            border: Border.all(color: garden.line),
          ),
        ),
        Row(children: [
          _step(
            '$words -',
            isRemoving ? Icons.delete_outline_rounded : Icons.remove_rounded,
            isRemoving ? palette.error : palette.text,
            onLess,
          ),
          Expanded(
            child: Center(
              child: AnimatedOpacity(
                duration: LavkooMotion.of(context).duration * .4,
                opacity: isBusy ? .45 : 1,
                child: onWrite == null
                    ? count
                    : _WrittenCount(
                        look: look,
                        quantity: quantity,
                        label: words,
                        onWrite: onWrite!,
                        child: count),
              ),
            ),
          ),
          _step('$words +', Icons.add_rounded, palette.primary, onMore),
        ]),
      ]),
    );
  }

  Widget _step(String label, IconData icon, Color color, VoidCallback? onTap) {
    void step() {
      LavkooTouch.selection();
      onTap!();
    }

    final isOff = isBusy || onTap == null;
    return Semantics(
      button: true,
      enabled: !isOff,
      label: label,
      child: InkResponse(
        radius: 24,
        onTap: isOff ? null : step,
        child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon,
                size: 20,
                color: onTap == null
                    ? look.palette.mutedText.withValues(alpha: .55)
                    : color)),
      ),
    );
  }
}

/// The count itself, which becomes a field of its own size once it is tapped.
class _WrittenCount extends StatefulWidget {
  const _WrittenCount({
    required this.look,
    required this.quantity,
    required this.label,
    required this.onWrite,
    required this.child,
  });

  final LavkooLook look;
  final int quantity;
  final String label;
  final ValueChanged<int> onWrite;
  final Widget child;

  @override
  State<_WrittenCount> createState() => _WrittenCountState();
}

class _WrittenCountState extends State<_WrittenCount> {
  final TextEditingController _words = TextEditingController();
  late final FocusNode _focus = FocusNode()..addListener(_leaveWhenDone);
  bool _isWriting = false;

  @override
  void dispose() {
    _focus.dispose();
    _words.dispose();
    super.dispose();
  }

  void _begin() {
    _words
      ..text = '${widget.quantity}'
      ..selection =
          TextSelection(baseOffset: 0, extentOffset: _words.text.length);
    setState(() => _isWriting = true);
    _focus.requestFocus();
  }

  void _leaveWhenDone() {
    if (_focus.hasFocus || !_isWriting) return;
    setState(() => _isWriting = false);
    final written = int.tryParse(_words.text);
    if (written != null && written != widget.quantity) widget.onWrite(written);
  }

  @override
  Widget build(BuildContext context) => _isWriting
      ? TextField(
          controller: _words,
          focusNode: _focus,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(5),
          ],
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: widget.look.figure(17, color: widget.look.palette.text),
          decoration: const InputDecoration.collapsed(hintText: ''),
          onTapOutside: (_) => _focus.unfocus(),
          onSubmitted: (_) => _focus.unfocus(),
        )
      : Semantics(
          button: true,
          label: '${widget.label} ${widget.quantity}',
          excludeSemantics: true,
          child: InkResponse(
            radius: 24,
            onTap: _begin,
            child: SizedBox(height: 48, child: Center(child: widget.child)),
          ),
        );
}
