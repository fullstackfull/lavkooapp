import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_tick.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/widgets/choice_price.dart';
import 'package:syriapharmacy/features/product_details/widgets/order_refusal.dart';
import 'package:syriapharmacy/features/product_details/widgets/product_ordering.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The product of the page and what goes with it, as one offer to put in the basket. Each is put there as from its own page, and nothing is
/// taken off for taking them together. It is not there where the shop does not want it, or has nothing that goes with the product.
class BoughtTogether extends StatefulWidget {
  const BoughtTogether({super.key, required this.choice, this.onAdded});

  /// Of the product of the page, as it is chosen there.
  final ProductChoice choice;
  final VoidCallback? onAdded;

  @override
  State<BoughtTogether> createState() => _BoughtTogetherState();
}

class _BoughtTogetherState extends State<BoughtTogether> {
  static const int _companions = 2;

  List<ProductChoice> _beside = const [];
  final Set<int?> _left = {};
  String? _refusal;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  Future<void> _ask() async {
    final isOffered =
        context.read<SplashController>().configModel?.offers('bought_together');
    if (isOffered != true) return;
    final beside = await context
        .read<ProductDetailsController>()
        .boughtWith(widget.choice.product.slug!);
    if (mounted) {
      setState(() => _beside = beside.take(_companions).toList());
    }
  }

  List<ProductChoice> get _taken => [
        widget.choice,
        for (final one in _beside)
          if (!_left.contains(one.product.id)) one
      ];

  double _total(BuildContext context) => _taken.fold(
      0,
      (sum, one) =>
          sum +
          (PriceConverter.convertWithDiscount(
                  context, one.price, one.discount, one.discountType,
                  quantity: one.quantity) ??
              0));

  Future<bool?> _add() async {
    setState(() => _refusal = null);
    for (final one in _taken) {
      final isDone = await ProductOrdering(context,
          choice: one,
          tell: (refusal) => setState(() => _refusal =
              '${keptApart(one.product.name ?? '')}: $refusal')).toTheBasket();
      if (!mounted) return isDone;
      if (isDone != true) return isDone ?? false;
    }
    widget.onAdded?.call();

    return true;
  }

  void _turn(ProductChoice one) {
    LavkooTouch.selection();
    setState(() => _left.remove(one.product.id) || _left.add(one.product.id));
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    if (_beside.isEmpty ||
        widget.choice.isGone ||
        ProductOrdering.isShopClosed(context, widget.choice.product)) {
      return const SizedBox.shrink();
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooHeading(getTranslated('bought_together', context)!,
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 12)),
      LavkooPane(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
        child: Column(children: [
          _Line(widget.choice, isOfThePage: true),
          for (final one in _beside)
            _Line(one,
                isTaken: !_left.contains(one.product.id),
                onTurn: () => _turn(one)),
          const SizedBox(height: 10),
          OrderRefusal(_refusal),
          LavkooOrderButton(
            look: look,
            label: getTranslated('add_them_to_the_cart', context)!,
            doneLabel: getTranslated('added_to_cart', context),
            failedLabel: getTranslated('try_again', context),
            note: LavkooMoney(
                PriceConverter.convertPrice(context, _total(context)),
                size: 15,
                color: look.palette.onPrimary),
            isBusy: context.watch<CartController>().addToCartLoading,
            onOrder: _add,
          ),
        ]),
      ),
    ]);
  }
}

class _Line extends StatelessWidget {
  const _Line(this.choice,
      {this.isOfThePage = false, this.isTaken = true, this.onTurn});

  final ProductChoice choice;
  final bool isOfThePage;
  final bool isTaken;
  final VoidCallback? onTurn;

  static const Size _niche = Size(52, 64);

  /// What was chosen of it, and how many where that is more than one.
  String get _kind => [
        if (choice.colour?.name case final shade?) shade,
        for (final (at, one)
            in (choice.product.choiceOptions ?? const []).indexed)
          one.options![at < choice.options.length ? choice.options[at] : 0]
              .trim(),
        if (choice.quantity > 1) '\u2066× ${choice.quantity}\u2069',
      ].map(keptApart).join(' · ');

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final product = choice.product;
    final name = product.name ?? '';
    final small = textRegular.copyWith(
        fontSize: 13, height: 1.35, color: palette.mutedText);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Expanded(
          child: InkWell(
            onTap: isOfThePage
                ? null
                : () => RouterHelper.getProductDetailsRoute(
                    action: RouteAction.push,
                    productId: product.id,
                    slug: product.slug),
            child: Row(children: [
              ExcludeSemantics(
                child: LavkooNiche(
                  width: _niche.width,
                  height: _niche.height,
                  child: CustomImageWidget(
                      image: choice.photo,
                      fit: BoxFit.cover,
                      drawnWidth: _niche.width),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isOfThePage)
                      Text(getTranslated('this_product', context)!,
                          style: small),
                    LavkooName(name,
                        style: textBold.copyWith(
                            fontSize: 14, height: 1.35, color: palette.text)),
                    if (_kind.isNotEmpty) Text(_kind, style: small),
                    LavkooMoney(writtenTotalOf(context, choice),
                        size: 16, color: palette.primary),
                  ],
                ),
              ),
            ]),
          ),
        ),
        if (onTurn case final onTurn?)
          LavkooTick(label: name, isChosen: isTaken, onTap: onTurn),
      ]),
    );
  }
}
