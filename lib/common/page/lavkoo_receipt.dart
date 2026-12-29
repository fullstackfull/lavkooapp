import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// One line of a [LavkooReceipt]: what it is, and how much. The amount rolls to its new value when
/// the shop's answer changes it.
class LavkooSum {
  const LavkooSum(this.name, this.amount,
      {this.isLess = false, bool? isSaved, this.note, this.below})
      : isSaved = isSaved ?? isLess;

  final String name;
  final double amount;

  /// Whether it is taken off the total.
  final bool isLess;

  /// Whether that is to the good of the customer, and is drawn so.
  final bool isSaved;

  /// A quiet word behind the name, such as what it is a part of.
  final String? note;

  /// What belongs to the line and has to be read with it, such as who pays a duty.
  final Widget? below;
}

/// The receipt: paper torn off the roll, with what a total is made of, and the [total] itself under
/// the line where the page does not say it elsewhere.
class LavkooReceipt extends StatelessWidget {
  const LavkooReceipt({
    super.key,
    required this.sums,
    this.title,
    this.total,
    this.child,
    this.write,
    this.margin = EdgeInsets.zero,
  });

  final String? title;
  final List<LavkooSum> sums;
  final LavkooSum? total;

  /// What is written under the sums, such as how it was paid.
  final Widget? child;

  /// As of [LavkooSumLine].
  final String Function(double amount)? write;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: PaneDecoration.of(look,
            kind: PaneKind.solid, outline: const ReceiptOutline()),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title case final title?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Semantics(
                    header: true,
                    child: Text(title,
                        style: tajawalHeavy.copyWith(
                            fontSize: 16, color: palette.text)),
                  ),
                ),
              for (final sum in sums) LavkooSumLine(sum, write: write),
              if (total case final total?) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: LavkooDots(),
                ),
                LavkooSumLine(total, isTotal: true, write: write),
              ],
              if (child case final child?) ...[
                const SizedBox(height: 8),
                child,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A [LavkooSum] as it stands on a receipt.
class LavkooSumLine extends StatelessWidget {
  const LavkooSumLine(this.sum, {super.key, this.isTotal = false, this.write});

  final LavkooSum sum;
  final bool isTotal;

  /// In what money, where that is not the shop's of today, as on an order of another market.
  final String Function(double amount)? write;

  /// The share of the line a total may take. A longer one stands under its name.
  static const double _mostBesideAName = .6;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
                builder: (context, room) => _line(context, room.maxWidth)),
            if (sum.below case final below?) below,
          ],
        ),
      );

  Widget _line(BuildContext context, double width) {
    final inFull = _drawn(context, _written(context, sum.amount));
    if (isTotal && inFull.widthIn(context) > width * _mostBesideAName) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _name(context),
          Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _amount(context)),
        ],
      );
    }
    return Row(children: [
      Expanded(child: _name(context)),
      const SizedBox(width: 14),
      ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width * .7),
        child: _amount(context),
      ),
    ]);
  }

  Widget _name(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    return Text.rich(
      TextSpan(text: sum.name, children: [
        if (sum.note case final note?)
          TextSpan(
              text: ' ${note.replaceAll(' ', '\u00A0')}',
              style:
                  textRegular.copyWith(fontSize: 13, color: palette.mutedText)),
      ]),
      style: isTotal
          ? tajawalHeavy.copyWith(fontSize: 16, color: palette.text)
          : textRegular.copyWith(fontSize: 14.5, color: palette.text),
    );
  }

  Widget _amount(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: LavkooCount(
          value: sum.amount,
          text: _written(context, sum.amount),
          write: (amount) => _written(context, amount),
          builder: _drawn,
        ),
      );

  LavkooMoney _drawn(BuildContext context, String words) {
    final look = LavkooLook.of(context);
    return LavkooMoney(words,
        size: isTotal ? 27 : 17,
        weight: isTotal ? null : FontWeight.w500,
        color: sum.isSaved ? look.garden.good : look.palette.text);
  }

  String _written(BuildContext context, double amount) =>
      '${sum.isLess ? '− ' : ''}${write?.call(amount) ?? PriceConverter.convertPrice(context, amount)}';
}

/// The dotted line between two parts of a paper.
class LavkooDots extends StatelessWidget {
  const LavkooDots({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 3,
        child: CustomPaint(
            painter: _DotsPainter(LavkooLook.of(context).garden.strongLine)),
      );
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter(this.colour);

  final Color colour;
  static const double _step = 7;

  @override
  void paint(Canvas canvas, Size size) {
    final dot = Paint()..color = colour;
    for (var x = 1.5; x < size.width; x += _step) {
      canvas.drawCircle(Offset(x, size.height / 2), 1.2, dot);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.colour != colour;
}
