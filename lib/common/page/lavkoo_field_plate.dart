import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The plate every field of a form lies on, whether it is written or chosen: its name goes up inside it, and what is wrong with it
/// stands under it.
InputDecoration fieldPlate(
  LavkooLook look, {
  String? label,
  bool isRequired = false,
  String? hint,
  Widget? before,
  Widget? after,
}) {
  /// How small a name gets when it goes up, by the platform's own measure.
  const raisedShare = .75;
  final palette = look.palette;
  final quiet = textRegular.copyWith(fontSize: 16, color: palette.mutedText);
  _FieldLine line(Color color, [double width = 1]) => _FieldLine(
      borderRadius: look.inputCorners,
      borderSide: BorderSide(color: color, width: width));

  return InputDecoration(
    filled: true,
    fillColor: look.garden.fill,
    contentPadding:
        EdgeInsets.symmetric(horizontal: 18, vertical: label == null ? 17 : 9),
    enabledBorder: line(palette.border),
    disabledBorder: line(look.garden.line),
    focusedBorder: line(palette.primary, 1.8),
    errorBorder: line(palette.error),
    focusedErrorBorder: line(palette.error, 1.8),
    errorMaxLines: 3,
    errorStyle:
        textMedium.copyWith(fontSize: 13, height: 1.5, color: palette.error),
    label: label == null
        ? null
        : Text.rich(TextSpan(text: label, children: [
            if (isRequired)
              TextSpan(text: ' *', style: TextStyle(color: palette.error)),
          ])),
    labelStyle: quiet,
    floatingLabelStyle: quiet.copyWith(fontSize: 13 / raisedShare),
    hintText: hint,
    hintStyle: quiet.copyWith(fontSize: 15),
    hintMaxLines: 2,
    prefixIcon: before,
    prefixIconConstraints: const BoxConstraints(minHeight: 48),
    suffixIcon: after,
  );
}

/// The line round a field whose name goes up inside it. The platform's own line has its names on it, and leaves a gap for them.
class _FieldLine extends OutlineInputBorder {
  const _FieldLine({super.borderRadius, super.borderSide});

  @override
  bool get isOutline => false;

  @override
  _FieldLine copyWith(
          {BorderSide? borderSide,
          BorderRadius? borderRadius,
          double? gapPadding}) =>
      _FieldLine(
          borderSide: borderSide ?? this.borderSide,
          borderRadius: borderRadius ?? this.borderRadius);

  @override
  _FieldLine scale(double t) => _FieldLine(
      borderRadius: borderRadius * t, borderSide: borderSide.scale(t));

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) =>
      a is _FieldLine ? _between(a, this, t) : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) =>
      b is _FieldLine ? _between(this, b, t) : super.lerpTo(b, t);

  static _FieldLine _between(_FieldLine a, _FieldLine b, double t) =>
      _FieldLine(
          borderRadius: BorderRadius.lerp(a.borderRadius, b.borderRadius, t)!,
          borderSide: BorderSide.lerp(a.borderSide, b.borderSide, t));

  @override
  void paint(Canvas canvas, Rect rect,
          {double? gapStart,
          double gapExtent = 0,
          double gapPercentage = 0,
          TextDirection? textDirection}) =>
      super.paint(canvas, rect, textDirection: textDirection);
}
