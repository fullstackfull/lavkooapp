import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_entries.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/features/wallet/domain/models/wallet_transaction_model.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The two sides of the wallet with the days between them: what came in on one, what went out on the other. A bonus the shop laid on
/// top of a payment stands under it as an entry of its own.
class WalletLedger extends StatelessWidget {
  const WalletLedger({super.key, required this.transactions});

  final List<WalletTransactionList> transactions;

  static const double spine = 28;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final head = textBold.copyWith(
        fontSize: 14, height: 1.4, color: look.garden.secondInk);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: CustomPaint(
        painter: _SpinePainter(look.garden.strongLine),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
                child: Text(getTranslated('came_in', context)!,
                    textAlign: TextAlign.center, style: head)),
            const SizedBox(width: spine),
            Expanded(
                child: Text(getTranslated('went_out', context)!,
                    textAlign: TextAlign.center, style: head)),
          ]),
          for (final MapEntry(key: day, value: entries)
              in entriesByDay(_entries(context)).entries) ...[
            _Day(day),
            for (final entry in entries) _Side(entry),
          ],
        ]),
      ),
    );
  }

  List<LavkooEntry> _entries(BuildContext context) => [
        for (final one in transactions) ...[
          LavkooEntry(
            title: [
              getTranslated(one.transactionType, context),
              if (one.paymentMethod case final method?)
                '${getTranslated('via', context)} ${method.replaceAll('_', ' ')}',
            ].join(' '),
            amount: PriceConverter.convertPrice(
                context, (one.credit ?? 0) > 0 ? one.credit : one.debit),
            when: DateTime.parse(one.createdAt!),
            isIn: (one.credit ?? 0) > 0,
          ),
          if ((one.adminBonus ?? 0) > 0)
            LavkooEntry(
              title: getTranslated('admin_bonus', context)!,
              amount: PriceConverter.convertPrice(context, one.adminBonus),
              when: DateTime.parse(one.createdAt!),
              isIn: true,
            ),
        ],
      ];
}

class _Day extends StatelessWidget {
  const _Day(this.day);

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 18, bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: look.palette.background,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: look.garden.strongLine),
        ),
        child: Text(dayInWords(context, day),
            style: textBold.copyWith(
                fontSize: 14, height: 1.3, color: look.palette.text)),
      ),
    );
  }
}

/// One movement on its side, joined to the spine.
class _Side extends StatelessWidget {
  const _Side(this.entry);

  final LavkooEntry entry;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final ink = entry.isIn ? look.garden.good : look.palette.text;
    final leaf = Expanded(
      child: MergeSemantics(
        child: LavkooPane(
          outline: RoundOutline.all(18),
          padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: LavkooMoney(
                  // The sign stands before the number in both directions of reading.
                  '\u2066${entry.isIn ? '+' : '−'}${entry.amount}\u2069',
                  size: 22,
                  color: ink,
                  smallColor: ink),
            ),
            const SizedBox(height: 3),
            Text(entry.title,
                style: textMedium.copyWith(
                    fontSize: 14, height: 1.45, color: look.palette.text)),
            Text('\u2068${DateConverter.timeOf(entry.when)}\u2069',
                style: textRegular.copyWith(
                    fontSize: 13, height: 1.45, color: look.palette.mutedText)),
          ]),
        ),
      ),
    );
    final knot = SizedBox(
      width: WalletLedger.spine,
      child: Center(
        child: Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: entry.isIn ? look.garden.good : look.palette.background,
            border: Border.all(color: ink, width: 2),
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
          children: entry.isIn
              ? [leaf, knot, const Spacer()]
              : [const Spacer(), knot, leaf]),
    );
  }
}

class _SpinePainter extends CustomPainter {
  const _SpinePainter(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawLine(
      Offset(size.width / 2, 4),
      Offset(size.width / 2, size.height),
      Paint()
        ..color = colour
        ..strokeWidth = 1.2);

  @override
  bool shouldRepaint(_SpinePainter old) => old.colour != colour;
}

/// The sides of the ledger before the shop has answered.
class WalletLedgerBones extends StatelessWidget {
  const WalletLedgerBones({super.key});

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(children: [
            for (var row = 0; row < 4; row++)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Row(children: [
                  if (row.isOdd) ...const [
                    Spacer(),
                    SizedBox(width: WalletLedger.spine),
                  ],
                  Expanded(
                      child: LavkooBone(
                          height: 92, outline: RoundOutline.all(18))),
                  if (row.isEven) ...const [
                    SizedBox(width: WalletLedger.spine),
                    Spacer(),
                  ],
                ]),
              ),
          ]),
        ),
      );
}
