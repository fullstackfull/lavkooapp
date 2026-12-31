import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_ticket.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/features/wallet/domain/models/wallet_bonus_model.dart';
import 'package:syriapharmacy/helper/amount_in_words.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// What the shop lays on top of money that is added, each offer a ticket of its own.
class WalletBonusWidget extends StatelessWidget {
  const WalletBonusWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<WalletController>().walletBonusModel;
    if (model == null) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 26),
        child: LavkooBones(
            child: LavkooBone(height: 112, outline: TicketOutline())),
      );
    }
    final bonuses = model.bonusList ?? const <BonusList>[];
    if (bonuses.isEmpty) return const SizedBox.shrink();
    final page = MediaQuery.sizeOf(context).width;

    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (index, bonus) in bonuses.indexed)
              Container(
                width: bonuses.length == 1 ? page - 32 : page * .82,
                margin: EdgeInsetsDirectional.only(start: index == 0 ? 0 : 12),
                child: _BonusTicket(bonus),
              ),
          ]),
        ),
      ),
    );
  }
}

/// What a bonus is worth, as the shop counts it: a share, or an amount.
String worthOfBonus(BuildContext context, BonusList bonus) {
  final worth = bonus.bonusAmount ?? 0;
  return bonus.bonusType == 'fixed'
      ? PriceConverter.convertPrice(context, worth)
      : AmountInWords.percent(worth.toStringAsFixed(worth % 1 == 0 ? 0 : 1), language: AmountInWords.languageOf(context));
}

class _BonusTicket extends StatelessWidget {
  const _BonusTicket(this.bonus);

  final BonusList bonus;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final quiet = textRegular.copyWith(
        fontSize: 13, height: 1.5, color: look.palette.mutedText);

    return LavkooTicket(
      worth: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(getTranslated('bonus', context)!,
              style: textBold.copyWith(
                  fontSize: 14, height: 1.4, color: look.garden.sandText)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: LavkooMoney('\u2066+${worthOfBonus(context, bonus)}\u2069',
                size: 30),
          ),
        ]),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 14, 14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(bonus.title ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textBold.copyWith(
                    fontSize: 15, height: 1.4, color: look.palette.text)),
            Text(
                getTranslated('wallet_bonus_from', context)!.replaceAll(
                    '{least}',
                    inOnePiece(PriceConverter.convertPrice(
                        context, bonus.minAddMoneyAmount))),
                style: quiet),
            if ((bonus.description ?? '').isNotEmpty)
              Text(bonus.description!,
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: quiet),
            if (DateTime.tryParse(bonus.endDateTime ?? '') case final end?)
              Text(
                  '${getTranslated('valid_till', context)} ${DateConverter.estimatedDate(end)}',
                  style: quiet),
          ],
        ),
      ),
    );
  }
}
