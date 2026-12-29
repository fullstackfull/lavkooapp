import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/shipping/domain/models/shipping_method_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What the shop itself says of having the product, bringing it, paying for it and taking it back.
/// What it does not say has no line.
class ProductFacts extends StatefulWidget {
  const ProductFacts({super.key, required this.choice});

  final ProductChoice choice;

  @override
  State<ProductFacts> createState() => _ProductFactsState();
}

class _ProductFactsState extends State<ProductFacts> {
  late final Future<List<ShippingMethodModel>> _ways = _askForTheWays();

  ProductDetailsModel get _product => widget.choice.product;
  ConfigModel? get _config => context.read<SplashController>().configModel;

  /// The shop's own ways are asked for only where an order is priced by them, not by its products.
  Future<List<ShippingMethodModel>> _askForTheWays() async {
    final isSentByTheShop = _product.addedBy == 'admin' ||
        _config?.shippingMethod == 'inhouse_shipping';
    final isPricedByOrder =
        _config?.inhouseSelectedShippingType == 'order_wise';
    if (!widget.choice.isPhysical || !isSentByTheShop || !isPricedByOrder) {
      return const [];
    }
    return context.read<ShippingController>().waysOfTheShop();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
      future: _ways,
      builder: (context, ways) {
        final facts = [
          _stock(context),
          if (widget.choice.least > 1)
            ProductFact.least(context, widget.choice.least),
          if (_delivery(context, ways.data ?? const []) case final delivery?)
            delivery,
          if (_payment case final payment?)
            ProductFact(
                icon: Icons.credit_card_rounded,
                words: getTranslated(payment, context) ?? ''),
          if (_daysToReturn case final days when days > 0)
            ProductFact(
                icon: Icons.replay_rounded,
                words: countedWords(context, days, 'days_to_return')),
        ];

        return Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: facts);
      });

  Widget _stock(BuildContext context) {
    final garden = LavkooLook.of(context).garden;
    if (!widget.choice.isPhysical) {
      return ProductFact(
          icon: Icons.download_rounded,
          words: getTranslated('digital_product', context) ?? '');
    }
    final isGone = widget.choice.isGone;
    return ProductFact(
      icon: isGone ? Icons.remove_circle_outline_rounded : Icons.check_rounded,
      colour: isGone ? null : garden.good,
      words: getTranslated(isGone ? 'out_of_stock' : 'in_stock', context) ?? '',
    );
  }

  /// The cheapest of the [ways], and how long that one takes.
  Widget? _delivery(BuildContext context, List<ShippingMethodModel> ways) {
    final priced = [
      for (final way in ways)
        if (way.cost != null) way,
    ]..sort((one, other) => one.cost!.compareTo(other.cost!));
    if (priced.isEmpty) return null;

    final way = priced.first;
    final from = getTranslated('delivery_from', context) ?? '';
    return ProductFact(
      icon: Icons.local_shipping_outlined,
      words: way.cost == 0
          ? getTranslated('free_delivery', context) ?? ''
          : from.replaceFirst(
              '%s', PriceConverter.convertPrice(context, way.cost)),
      more: way.duration,
    );
  }

  String? get _payment {
    final isPaidOnline = _config?.digitalPayment ?? false;
    final isPaidAtTheDoor =
        widget.choice.isPhysical && (_config?.cashOnDelivery ?? false);
    return switch ((isPaidOnline, isPaidAtTheDoor)) {
      (true, true) => 'online_or_on_delivery',
      (true, false) => 'digital_payment',
      (false, true) => 'cash_on_delivery',
      _ => null,
    };
  }

  int get _daysToReturn =>
      _product.refundable == 1 ? _config?.refundDayLimit ?? 0 : 0;
}

/// One thing the shop says of a product.
class ProductFact extends StatelessWidget {
  const ProductFact(
      {super.key,
      required this.icon,
      required this.words,
      this.more,
      this.colour});

  /// That fewer than [least] of it are not sold.
  static ProductFact least(BuildContext context, int least) => ProductFact(
      icon: Icons.layers_outlined,
      words: '${getTranslated('minimum_order_quantity', context)} $least');

  final IconData icon;
  final String words;

  /// In the shop's own language, whatever the page is read in.
  final String? more;
  final Color? colour;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: colour ?? palette.mutedText),
        const SizedBox(width: 12),
        Expanded(
          child: Wrap(spacing: 10, children: [
            Text(words,
                style: (colour == null ? textMedium : textBold).copyWith(
                    fontSize: 14.5,
                    height: 1.45,
                    color: colour ?? palette.text)),
            if (more case final more? when more.trim().isNotEmpty)
              Text(more,
                  textDirection: directionOf(more),
                  style: textRegular.copyWith(
                      fontSize: 14, height: 1.5, color: palette.mutedText)),
          ]),
        ),
      ]),
    );
  }
}
