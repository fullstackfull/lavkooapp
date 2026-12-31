import 'dart:math';

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/helper/amount_in_words.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// An amount as the money writer wrote it, drawn thin and large, with its currency and its fraction
/// smaller. It is one text, and reads exactly as it was written.
class LavkooMoney extends StatelessWidget {
  const LavkooMoney(
    this.written, {
    super.key,
    this.size = 20,
    this.color,
    this.smallColor,
    this.weight,
    this.maxLines = 1,
    this.textAlign,
  });

  final String written;

  /// Of the whole figures; what is smaller is measured from it.
  final double size;
  final Color? color;

  /// Of the currency and the fraction, where they are quieter than the figure.
  final Color? smallColor;

  /// The figure's own where it has to be heavier than figures of its size are.
  final FontWeight? weight;
  final int maxLines;
  final TextAlign? textAlign;

  static const double _smallShare = .6;
  static const double _leastSmall = 13;

  /// An amount steps down further than words would, because it is never cut.
  static const double least = .5;

  static final RegExp _figure = RegExp(r'[-−+]?\d[\d,٬]*');
  static final RegExp _amount =
      RegExp(r'^[^\d]{0,8}[-−]?\d[\d,٬]*([.٫]\d+)?[^\d]{0,8}$');
  static final RegExp _fraction = RegExp(r'^[.٫]\d+');

  /// The same where a comma stands before the decimals: "1 234,50 €", "1.234,50 €".
  static final RegExp _figureWithAComma =
      RegExp(r'[-−+]?(\d{1,3}([.\u00A0\u202F]\d{3})+|\d+)');
  static final RegExp _amountWithAComma = RegExp(
      r'^[^\d]{0,8}[-−]?(\d{1,3}([.\u00A0\u202F]\d{3})+|\d+)(,\d+)?[^\d]{0,8}$');
  static final RegExp _fractionWithAComma = RegExp(r'^,\d+');

  /// A share, "12.5%", and a bare count, "1,234", are written alike in every language.
  static final RegExp _isNoAmount =
      RegExp(r'\d\.\d{1,2}(?!\d)|^[1-9]\d{0,2}(,\d{3})+$');

  static bool _hasAComma(String written, String? language) =>
      AmountInWords.hasMarksOfItsOwn(language) && !_isNoAmount.hasMatch(written);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    return LavkooWholeWords(
      Text.rich(
        _inParts(look, AmountInWords.languageOf(context)),
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        textAlign: textAlign,
        style: _whole(look),
      ),
      least: least,
    );
  }

  /// How much room it asks for on one line, in letters as large as the reader wants them.
  double widthIn(BuildContext context) {
    final look = LavkooLook.of(context);
    final line = TextPainter(
      text: TextSpan(
          style: DefaultTextStyle.of(context).style.merge(_whole(look)),
          children: [_inParts(look, AmountInWords.languageOf(context))]),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = line.width;
    line.dispose();
    return width;
  }

  TextSpan _inParts(LavkooLook look, String? language) => TextSpan(children: [
        for (final (words, isWhole) in partsOf(written, language: language))
          TextSpan(
              text: words,
              style:
                  isWhole ? null : _small(look, isLetters: !_isFigure(words))),
      ]);

  TextStyle _whole(LavkooLook look) =>
      look.figure(size, color: color).copyWith(fontWeight: weight);

  TextStyle _small(LavkooLook look, {required bool isLetters}) => TextStyle(
        fontSize: min(size, max(_leastSmall, size * _smallShare)),
        fontWeight: isLetters ? FontWeight.w500 : weight,
        letterSpacing: 0,
        color: smallColor ?? color ?? look.palette.text,
      );

  /// Whether [written] is one amount and nothing more, with or without its currency, as it is written in any language of the shop.
  static bool isAmount(String written) =>
      _amount.hasMatch(written) || _amountWithAComma.hasMatch(written);

  static bool _isFigure(String words) =>
      _fraction.hasMatch(words) || _fractionWithAComma.hasMatch(words);

  /// The pieces of [written] in their order, each with whether it is the whole part of a figure.
  @visibleForTesting
  static List<(String, bool)> partsOf(String written, {String? language}) {
    final parts = <(String, bool)>[];
    final hasAComma = _hasAComma(written, language);
    var at = 0;
    for (final figure
        in (hasAComma ? _figureWithAComma : _figure).allMatches(written)) {
      if (figure.start < at) continue;
      if (figure.start > at) {
        parts.add((written.substring(at, figure.start), false));
      }
      parts.add((figure[0]!, true));
      at = figure.end;
      final fraction = (hasAComma ? _fractionWithAComma : _fraction)
          .firstMatch(written.substring(at));
      if (fraction != null) {
        parts.add((fraction[0]!, false));
        at += fraction.end;
      }
    }
    if (at < written.length) parts.add((written.substring(at), false));
    return parts;
  }
}

/// A figure that goes to its new value instead of jumping there, and can be caught on the way.
///
/// It ends on exactly [text], the words the shop or the money writer gave, and never on a sum of
/// its own; until then every step is written by [write]. A screen reader hears [text] at once.
class LavkooCount extends StatefulWidget {
  const LavkooCount({
    super.key,
    required this.value,
    required this.text,
    required this.write,
    this.from,
    this.builder,
    this.style,
  });

  final double value;
  final String text;
  final String Function(double value) write;

  /// Where it sets out from the first time it is seen; null is simply there.
  final double? from;

  /// How the words of a step are drawn, such as by a [LavkooMoney].
  final Widget Function(BuildContext context, String words)? builder;
  final TextStyle? style;

  static const Duration time = Duration(milliseconds: 600);

  @override
  State<LavkooCount> createState() => _LavkooCountState();
}

class _LavkooCountState extends State<LavkooCount>
    with SingleTickerProviderStateMixin {
  late final AnimationController _way =
      AnimationController(vsync: this, duration: LavkooCount.time, value: 1);
  late double _from = widget.value;
  bool _hasSetOut = false;

  double get _now =>
      _from +
      (widget.value - _from) * Curves.easeOutCubic.transform(_way.value);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasSetOut) return;
    _hasSetOut = true;
    if (widget.from case final from? when from != widget.value) _setOut(from);
  }

  @override
  void didUpdateWidget(LavkooCount old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value) return;
    final reached =
        _from + (old.value - _from) * Curves.easeOutCubic.transform(_way.value);
    _setOut(reached);
  }

  void _setOut(double from) {
    _from = from;
    if (LavkooMotion.of(context).distance == 0) {
      _way.value = 1;
    } else {
      _way.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _way.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: widget.text,
        excludeSemantics: true,
        child: AnimatedBuilder(
          animation: _way,
          builder: (context, _) {
            final words = _way.isCompleted ? widget.text : widget.write(_now);
            return widget.builder?.call(context, words) ??
                Text(words, maxLines: 1, style: widget.style);
          },
        ),
      );
}

/// A small whole number that rolls to the next one as a counter does: upwards when it grows,
/// downwards when it shrinks. At rest it is one text.
class LavkooRoll extends StatefulWidget {
  const LavkooRoll(this.number, {super.key, this.style, this.write});

  final int number;
  final TextStyle? style;

  /// How it is written where it is not simply its digits, as `9+`.
  final String Function(int number)? write;

  static const Duration time = Duration(milliseconds: 280);

  @override
  State<LavkooRoll> createState() => _LavkooRollState();
}

class _LavkooRollState extends State<LavkooRoll> {
  bool _isGrowing = true;

  @override
  void didUpdateWidget(LavkooRoll old) {
    super.didUpdateWidget(old);
    if (old.number != widget.number) {
      _isGrowing = widget.number > old.number;
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = widget.write?.call(widget.number) ?? '${widget.number}';
    final mayMove = LavkooMotion.of(context).distance > 0;

    return ClipRect(
      clipBehavior: Clip.hardEdge,
      child: AnimatedSwitcher(
        duration: mayMove ? LavkooRoll.time : Duration.zero,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          final isComing = child.key == ValueKey(words);
          final from = isComing == _isGrowing ? 1.0 : -1.0;
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(begin: Offset(0, from), end: Offset.zero)
                  .animate(animation),
              child: child,
            ),
          );
        },
        child: Text(
          words,
          key: ValueKey(words),
          maxLines: 1,
          textDirection: TextDirection.ltr,
          style: widget.style ?? textBold,
        ),
      ),
    );
  }
}

/// How many of something wait behind a round button: a small lamp on its shoulder that pops as the
/// number rolls to the next one.
class LavkooCountMark extends StatefulWidget {
  const LavkooCountMark(this.count, {super.key});

  final int count;

  static const int _most = 99;

  @override
  State<LavkooCountMark> createState() => _LavkooCountMarkState();
}

class _LavkooCountMarkState extends State<LavkooCountMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _popped = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 320), value: 1);

  static final Animatable<double> _size = TweenSequence([
    TweenSequenceItem(tween: Tween<double>(begin: .4, end: 1.25), weight: 55),
    TweenSequenceItem(tween: Tween<double>(begin: 1.25, end: 1), weight: 45),
  ]);

  @override
  void didUpdateWidget(LavkooCountMark old) {
    super.didUpdateWidget(old);
    if (old.count != widget.count && LavkooMotion.of(context).distance > 0) {
      _popped.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _popped.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final garden = look.garden;

    return ScaleTransition(
      scale: _size.animate(_popped),
      child: Container(
        constraints: const BoxConstraints(minWidth: 21, minHeight: 21),
        padding: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          gradient: garden.lampCard,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: look.palette.surface, width: 1.4),
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: MediaQuery.withNoTextScaling(
            child: LavkooRoll(
              widget.count,
              write: (count) => count > LavkooCountMark._most
                  ? '${LavkooCountMark._most}+'
                  : '$count',
              style: textBold.copyWith(
                  fontSize: 12, height: 1.2, color: garden.lampCardInk),
            ),
          ),
        ),
      ),
    );
  }
}
