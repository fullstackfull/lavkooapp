import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Two prices in words: from one to the other, or what lies on one side of the only one.
String pricesWritten(BuildContext context, double? least, double? most) {
  String written(double price) =>
      keptApart(PriceConverter.convertPrice(context, price));

  return getTranslated(
          least == null
              ? 'price_up_to'
              : most == null
                  ? 'price_from'
                  : 'price_from_to',
          context)!
      .replaceFirst('{from}', least == null ? '' : written(least))
      .replaceFirst('{to}', most == null ? '' : written(most));
}

/// The least and the most a product may cost: two figures to write, and the lit piece of a road between them to push together with a finger.
/// Whoever leaves an end of the road where it is has not asked for a price on that side.
class PriceRoad extends StatefulWidget {
  const PriceRoad({
    super.key,
    required this.least,
    required this.most,
    required this.lowest,
    required this.highest,
    required this.onChange,
  });

  /// In the shop's own money, like every price here.
  final double? least;
  final double? most;

  /// Where the road begins and ends. Without both there are only the figures.
  final double? lowest;
  final double? highest;
  final void Function(double? least, double? most) onChange;

  @override
  State<PriceRoad> createState() => _PriceRoadState();
}

class _PriceRoadState extends State<PriceRoad> {
  final _from = TextEditingController();
  final _to = TextEditingController();
  bool _isWritten = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isWritten) return;
    _isWritten = true;
    _write(widget.least, widget.most);
  }

  /// What was chosen may change from elsewhere, when everything is taken back. What a finger is writing is left as it is.
  @override
  void didUpdateWidget(PriceRoad old) {
    super.didUpdateWidget(old);
    if (widget.least != _read(_from) || widget.most != _read(_to)) {
      _write(widget.least, widget.most);
    }
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  /// How much of the customer's money one of the shop's own comes to.
  double get _rate {
    const much = 1000000.0;
    final code = PriceConverter.currencyCodeToSend(context);
    final told = code == null
        ? null
        : PriceConverter.amountIn(context, much, currencyCode: code);

    return told == null || told <= 0 ? 1 : told / much;
  }

  double? _read(TextEditingController field) {
    final typed = double.tryParse(field.text);

    return typed == null ? null : typed / _rate;
  }

  String _typed(double? price) => price == null
      ? ''
      : PriceConverter.amountToType(context, price * _rate)
          .replaceFirst(RegExp(r'\.0+$'), '');

  void _write(double? least, double? most) {
    _from.text = _typed(least);
    _to.text = _typed(most);
  }

  void _push(RangeValues ends) {
    final lowest = widget.lowest!;
    final highest = widget.highest!;
    final least = ends.start <= lowest ? null : ends.start;
    final most = ends.end >= highest ? null : ends.end;
    _write(least, most);
    widget.onChange(_read(_from), _read(_to));
  }

  void _type(String _) => widget.onChange(_read(_from), _read(_to));

  @override
  Widget build(BuildContext context) {
    final lowest = widget.lowest;
    final highest = widget.highest;
    final hasRoad = lowest != null && highest != null && highest > lowest;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(children: [
        Row(children: [
          for (final (field, words, bound) in [
            (_from, 'min_price', lowest),
            (_to, 'max_price', highest),
          ]) ...[
            if (field == _to) const SizedBox(width: 12),
            Expanded(
              child: _Price(
                field: field,
                name: getTranslated(words, context)!,
                hint: hasRoad ? _typed(bound) : '',
                onType: _type,
              ),
            ),
          ],
        ]),
        if (hasRoad) ...[
          const SizedBox(height: 6),
          _Road(
            ends: RangeValues(
              (widget.least ?? lowest).clamp(lowest, highest),
              (widget.most ?? highest).clamp(lowest, highest),
            ).inOrder,
            lowest: lowest,
            highest: highest,
            onPush: _push,
          ),
        ],
      ]),
    );
  }
}

extension on RangeValues {
  RangeValues get inOrder => start <= end ? this : RangeValues(end, start);
}

/// A figure to write, with what it is over it and the mark of its money beside it.
class _Price extends StatefulWidget {
  const _Price({
    required this.field,
    required this.name,
    required this.hint,
    required this.onType,
  });

  final TextEditingController field;
  final String name;
  final String hint;
  final ValueChanged<String> onType;

  @override
  State<_Price> createState() => _PriceState();
}

class _PriceState extends State<_Price> {
  late final _focus = FocusNode()..addListener(_redraw);

  void _redraw() => setState(() {});

  @override
  void dispose() {
    _focus
      ..removeListener(_redraw)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final muted = look.palette.mutedText;
    final decimals = PriceConverter.decimalsToType(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _focus.requestFocus,
      child: AnimatedContainer(
        duration: LavkooMotion.of(context).duration * .6,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        decoration: BoxDecoration(
          color: look.garden.fill,
          borderRadius: look.innerCorners,
          border: Border.all(
              color: _focus.hasFocus ? look.garden.sand : look.garden.line,
              width: 1.4),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ExcludeSemantics(
            child: Text(widget.name,
                style: textRegular.copyWith(fontSize: 13, color: muted)),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Semantics(
                  label: widget.name,
                  child: TextField(
                    controller: widget.field,
                    focusNode: _focus,
                    onChanged: widget.onType,
                    textDirection: TextDirection.ltr,
                    textAlign: Directionality.of(context) == TextDirection.rtl
                        ? TextAlign.right
                        : TextAlign.left,
                    keyboardType:
                        TextInputType.numberWithOptions(decimal: decimals > 0),
                    inputFormatters: [_Digits(decimals)],
                    style: look.figure(24, color: look.palette.text),
                    decoration: InputDecoration(
                        isCollapsed: true,
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        hintText: widget.hint,
                        hintStyle: look.figure(24,
                            color: muted.withValues(alpha: .62))),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(PriceConverter.currencySymbolToShow(context) ?? '',
                  style: textMedium.copyWith(fontSize: 13, color: muted)),
            ],
          ),
        ]),
      ),
    );
  }
}

/// Digits of any keyboard, with as many after the point as the money has.
class _Digits extends TextInputFormatter {
  const _Digits(this.decimals);

  final int decimals;

  static const int _arabicZero = 0x660;
  static const int _persianZero = 0x6F0;

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue old, TextEditingValue now) {
    final written = String.fromCharCodes([
      for (final sign in now.text.runes)
        if (sign >= _arabicZero && sign < _arabicZero + 10)
          sign - _arabicZero + 0x30
        else if (sign >= _persianZero && sign < _persianZero + 10)
          sign - _persianZero + 0x30
        else if (sign == 0x66B || sign == 0x2C)
          0x2E
        else
          sign
    ]);
    final after = decimals > 0 ? '(\\.\\d{0,$decimals})?' : '';
    final isAmount = RegExp('^\\d{0,12}$after\$').hasMatch(written);

    return isAmount ? now.copyWith(text: written) : old;
  }
}

/// The road between the lowest and the highest price of the shop. What is asked for is lit, and a lamp stands at each end of it.
class _Road extends StatelessWidget {
  const _Road({
    required this.ends,
    required this.lowest,
    required this.highest,
    required this.onPush,
  });

  final RangeValues ends;
  final double lowest;
  final double highest;
  final ValueChanged<RangeValues> onPush;

  /// About a hundredth of the road, rounded to a price somebody would write.
  double get _step {
    final hundredth = (highest - lowest) / 100;
    final size = math.pow(10, (math.log(hundredth) / math.ln10).floor());
    for (final many in const [1, 2, 5]) {
      if (many * size >= hundredth) return (many * size).toDouble();
    }

    return size * 10;
  }

  double _rounded(double price) {
    if (price <= lowest) return lowest;
    if (price >= highest) return highest;

    return ((price / _step).round() * _step).clamp(lowest, highest).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final garden = LavkooLook.of(context).garden;

    return SliderTheme(
      data: SliderThemeData(
        trackHeight: 4,
        rangeThumbShape: _Lamp(garden.lamp, garden.lampGlow),
        rangeTrackShape: _LitRoad(garden.lamp),
        inactiveTrackColor: garden.strongLine,
        activeTrackColor: garden.sand,
        overlayShape: SliderComponentShape.noOverlay,
        rangeTickMarkShape:
            const RoundRangeSliderTickMarkShape(tickMarkRadius: 0),
        showValueIndicator: ShowValueIndicator.never,
        minThumbSeparation: 26,
      ),
      child: SizedBox(
        height: 48,
        child: RangeSlider(
          values: ends,
          min: lowest,
          max: highest,
          semanticFormatterCallback: (price) =>
              PriceConverter.convertPrice(context, _rounded(price)),
          onChanged: (moved) {
            final to = RangeValues(_rounded(moved.start), _rounded(moved.end));
            if (to != ends) onPush(to);
          },
        ),
      ),
    );
  }
}

class _Lamp extends RangeSliderThumbShape {
  const _Lamp(this.light, this.glow);

  final Gradient light;
  final Color glow;

  static const double _size = 26;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.square(_size);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    bool isDiscrete = false,
    bool isEnabled = false,
    bool? isOnTop,
    TextDirection? textDirection,
    required SliderThemeData sliderTheme,
    Thumb? thumb,
    bool? isPressed,
  }) {
    final canvas = context.canvas;
    final disc = Rect.fromCircle(center: center, radius: _size / 2);
    canvas
      ..drawCircle(
          center.translate(0, 3),
          _size / 2,
          Paint()
            ..color = glow
            ..maskFilter = MaskFilter.blur(
                BlurStyle.normal, 5 + 4 * activationAnimation.value))
      ..drawCircle(
          center, _size / 2, Paint()..shader = light.createShader(disc))
      ..drawCircle(
          center, 4, Paint()..color = Colors.black.withValues(alpha: .28));
  }
}

class _LitRoad extends RoundedRectRangeSliderTrackShape {
  const _LitRoad(this.light);

  final Gradient light;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset startThumbCenter,
    required Offset endThumbCenter,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
    double additionalActiveTrackHeight = 0,
  }) {
    final whole = getPreferredRect(
        parentBox: parentBox,
        offset: offset,
        sliderTheme: sliderTheme,
        isEnabled: isEnabled,
        isDiscrete: isDiscrete);
    final round = Radius.circular(whole.height / 2);
    final lit = Rect.fromLTRB(
        math.min(startThumbCenter.dx, endThumbCenter.dx),
        whole.top - .5,
        math.max(startThumbCenter.dx, endThumbCenter.dx),
        whole.bottom + .5);
    context.canvas
      ..drawRRect(RRect.fromRectAndRadius(whole, round),
          Paint()..color = sliderTheme.inactiveTrackColor!)
      ..drawRRect(RRect.fromRectAndRadius(lit, round),
          Paint()..shader = light.createShader(whole));
  }
}
