import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_balance.dart';
import 'package:syriapharmacy/features/wallet/domain/models/wallet_transaction_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// What came into the wallet and what was paid from it. A bonus the shop laid on top of a payment stands under it as an entry of its own.
class WalletLedger extends StatelessWidget {
  const WalletLedger({super.key, required this.transactions});

  final List<WalletTransactionList> transactions;

  @override
  Widget build(BuildContext context) {
    String price(double? amount) =>
        PriceConverter.convertPrice(context, amount);

    return LavkooLedger(entries: [
      for (final one in transactions) ...[
        LavkooEntry(
          title: [
            getTranslated(one.transactionType, context),
            if (one.paymentMethod case final method?)
              '${getTranslated('via', context)} ${method.replaceAll('_', ' ')}',
          ].join(' '),
          amount: price((one.credit ?? 0) > 0 ? one.credit : one.debit),
          when: DateTime.parse(one.createdAt!),
          isIn: (one.credit ?? 0) > 0,
        ),
        if ((one.adminBonus ?? 0) > 0)
          LavkooEntry(
            title: getTranslated('admin_bonus', context)!,
            amount: price(one.adminBonus),
            when: DateTime.parse(one.createdAt!),
            isIn: true,
            icon: Icons.redeem_rounded,
          ),
      ],
    ]);
  }
}
