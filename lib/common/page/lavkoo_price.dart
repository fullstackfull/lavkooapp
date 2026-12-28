import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:syriapharmacy/common/basewidget/crossed_out_text.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What a thing costs now, what it cost before and how much is taken off it, in this order and on
/// one line where there is room for it. Where there is not, what it cost before and what is taken off go to the next line together.
class LavkooPrice extends StatelessWidget {
  const LavkooPrice(
    this.written, {
    super.key,
    this.former,
    this.saving,
    this.size = 20,
    this.color,
    this.formerColor,
    this.isCentred = false,
    this.hasFormerAbove = false,
    this.button,
  });

  /// As the money writer wrote it.
  final String written;
  final String? former;

  /// As [LavkooSaving.written] writes it.
  final String? saving;
  final double size;
  final Color? color;

  /// The quiet ink of the page where nothing is said.
  final Color? formerColor;
  final bool isCentred;

  /// Whether what it cost before stands over it. Prices beside each other are on one line then, whether something is taken off or not.
  final bool hasFormerAbove;

  /// A round one at the end of the line. Where the whole amount has no room beside it, it stands one line lower.
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    final amount = LavkooMoney(written,
        size: size, color: color ?? LavkooLook.of(context).palette.primary);
    final before = former == null && saving == null
        ? null
        : _inOneLine([
            if (former case final former?)
              LavkooFormerPrice(former, color: formerColor),
            if (saving case final saving?) LavkooSaving(saving),
          ]);

    return switch (button) {
      null => _inOneLine([amount, if (before != null) before]),
      final button => _AmountAndButton(
          amount: amount,
          before: before,
          button: button,
          isCentred: isCentred,
          isBeforeAbove: hasFormerAbove),
    };
  }

  Widget _inOneLine(List<Widget> parts) => Wrap(
        alignment: isCentred ? WrapAlignment.center : WrapAlignment.start,
        spacing: 8,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: parts,
      );
}

/// A price that no longer holds.
class LavkooFormerPrice extends StatelessWidget {
  const LavkooFormerPrice(this.written,
      {super.key, this.size = 13, this.color});

  final String written;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => LavkooWholeWords(
        CrossedOutText(
          written,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textRegular.copyWith(
              fontSize: size,
              height: 1.3,
              color: color ?? LavkooLook.of(context).palette.mutedText),
        ),
        least: LavkooMoney.least,
      );
}

/// How much is taken off a price: written in one way and drawn in one colour wherever it stands.
class LavkooSaving extends StatelessWidget {
  const LavkooSaving(this.saving, {super.key, this.corners});

  final String saving;

  /// The theme's own for its badges where nothing is said.
  final BorderRadius? corners;

  /// The sign before the number, in every language.
  static String written(num percent) => '−$percent%';

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final (ground, ink) = coloursOf(look, look.palette.highlight,
        ink: look.experience.light.text);

    return LavkooTag(
      saving,
      color: ground,
      ink: ink,
      corners: corners ??
          BorderRadius.circular(
              look.components.badge == LookBadge.pill ? 99 : 8),
    );
  }

  /// The ground and the ink of a mark of [colour]: mixed into white where the theme's marks are
  /// soft, the same as on the website.
  static (Color, Color) coloursOf(LavkooLook look, Color colour,
          {required Color ink}) =>
      look.components.badge == LookBadge.soft
          ? (
              Color.lerp(Colors.white, colour, .34)!,
              look.experience.light.text,
            )
          : (colour, ink);
}

/// A word or a number on a small plate of its own.
class LavkooTag extends StatelessWidget {
  const LavkooTag(
    this.text, {
    super.key,
    required this.color,
    required this.ink,
    this.corners = const BorderRadius.all(Radius.circular(99)),
  });

  final String text;
  final Color color;
  final Color ink;
  final BorderRadius corners;

  /// "−15%" and "#1" are read from the left in every language, with the sign before the number.
  static final RegExp _isANumber = RegExp(r'^[#−\d%]+$');

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: color, borderRadius: corners),
        child: LavkooWholeWords(Text(
          text,
          maxLines: 1,
          textDirection: _isANumber.hasMatch(text) ? TextDirection.ltr : null,
          style: textBold.copyWith(fontSize: 13, height: 1.3, color: ink),
        )),
      );
}

enum _Part { amount, before, button }

class _AmountAndButton
    extends SlottedMultiChildRenderObjectWidget<_Part, RenderBox> {
  const _AmountAndButton({
    required this.amount,
    required this.before,
    required this.button,
    required this.isCentred,
    required this.isBeforeAbove,
  });

  final Widget amount;
  final Widget? before;
  final Widget button;
  final bool isCentred;
  final bool isBeforeAbove;

  @override
  Iterable<_Part> get slots => _Part.values;

  @override
  Widget? childForSlot(_Part slot) => switch (slot) {
        _Part.amount => amount,
        _Part.before => before,
        _Part.button => button,
      };

  @override
  SlottedContainerRenderObjectMixin<_Part, RenderBox> createRenderObject(
          BuildContext context) =>
      _RenderAmountAndButton(
          Directionality.of(context), isCentred, isBeforeAbove);

  @override
  void updateRenderObject(BuildContext context,
          covariant _RenderAmountAndButton renderObject) =>
      renderObject
        ..direction = Directionality.of(context)
        ..isCentred = isCentred
        ..isBeforeAbove = isBeforeAbove;
}

class _RenderAmountAndButton extends RenderBox
    with SlottedContainerRenderObjectMixin<_Part, RenderBox> {
  _RenderAmountAndButton(this._direction, this._isCentred, this._isBeforeAbove);

  static const double _beforeTheButton = 8;
  static const double _betweenLines = 2;

  TextDirection _direction;
  set direction(TextDirection direction) {
    if (direction == _direction) return;
    _direction = direction;
    markNeedsLayout();
  }

  bool _isCentred;
  set isCentred(bool isCentred) {
    if (isCentred == _isCentred) return;
    _isCentred = isCentred;
    markNeedsLayout();
  }

  bool _isBeforeAbove;
  set isBeforeAbove(bool isBeforeAbove) {
    if (isBeforeAbove == _isBeforeAbove) return;
    _isBeforeAbove = isBeforeAbove;
    markNeedsLayout();
  }

  RenderBox get _amount => childForSlot(_Part.amount)!;
  RenderBox? get _before => childForSlot(_Part.before);
  RenderBox get _button => childForSlot(_Part.button)!;

  /// Measures the parts in [width] with [measure], and tells [place] how far each stands from the start and from the top.
  Size _arrange(double width, ChildLayouter measure,
      [void Function(RenderBox part, double from, double top, Size size)?
          place]) {
    final button = measure(_button, const BoxConstraints());
    final besideIt =
        width - button.width - (button.width > 0 ? _beforeTheButton : 0);
    final hasRoom = _amount.getMinIntrinsicWidth(double.infinity) <= besideIt;
    final first = hasRoom ? besideIt : width;
    final amount = measure(_amount, BoxConstraints(maxWidth: first));
    final before = switch (_before) {
      final before? => measure(
          before, BoxConstraints(maxWidth: _isBeforeAbove ? width : besideIt)),
      null => Size.zero,
    };
    double from(Size part, double room) =>
        _isCentred ? (room - part.width) / 2 : 0;

    if (_isBeforeAbove) {
      final line = before.height > 0 ? before.height + _betweenLines : 0.0;
      final beside = math.max(amount.height, button.height);
      final height = line +
          (hasRoom ? beside : amount.height + _betweenLines + button.height);
      if (place != null) {
        if (_before case final part?) {
          place(part, from(before, before.width > first ? width : first), 0,
              before);
        }
        place(_amount, from(amount, first),
            hasRoom ? line + (beside - amount.height) / 2 : line, amount);
        place(
            _button,
            width - button.width,
            hasRoom
                ? line + (beside - button.height) / 2
                : height - button.height,
            button);
      }
      return Size(width, height);
    }

    final second =
        amount.height + (before.height > 0 || !hasRoom ? _betweenLines : 0);
    final words = second + before.height;
    final height = hasRoom
        ? math.max(words, button.height)
        : second + math.max(before.height, button.height);

    if (place != null) {
      final top = hasRoom ? height - words : 0.0;
      place(_amount, from(amount, first), top, amount);
      if (_before case final part?) {
        place(part, from(before, besideIt), top + second, before);
      }
      place(_button, width - button.width, height - button.height, button);
    }
    return Size(width, height);
  }

  @override
  void performLayout() => size = constraints.constrain(
      _arrange(constraints.maxWidth, ChildLayoutHelper.layoutChild, _stand));

  void _stand(RenderBox part, double from, double top, Size size) =>
      (part.parentData! as BoxParentData).offset = Offset(
          _direction == TextDirection.ltr
              ? from
              : constraints.maxWidth - from - size.width,
          top);

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
      _arrange(constraints.maxWidth, ChildLayoutHelper.dryLayoutChild));

  @override
  double computeMinIntrinsicHeight(double width) =>
      _arrange(width, ChildLayoutHelper.dryLayoutChild).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  double computeMinIntrinsicWidth(double height) => math.max(
      _amount.getMinIntrinsicWidth(height),
      _button.getMinIntrinsicWidth(height));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _amount.getMaxIntrinsicWidth(height) +
      _beforeTheButton +
      _button.getMaxIntrinsicWidth(height);

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final part in children) {
      context.paintChild(
          part, offset + (part.parentData! as BoxParentData).offset);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      children.any((part) => result.addWithPaintOffset(
          offset: (part.parentData! as BoxParentData).offset,
          position: position,
          hitTest: (result, at) => part.hitTest(result, position: at)));
}
