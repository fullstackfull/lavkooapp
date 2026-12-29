import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/compare/domain/models/attribute_model.dart';
import 'package:syriapharmacy/features/compare/widgets/compared_product.dart';
import 'package:syriapharmacy/features/compare/widgets/side_by_side.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/shade_pan.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What the products of the comparison are called, each under its niche.
class ComparedNames extends StatelessWidget {
  const ComparedNames(this.products, {super.key, required this.places});

  final List<Product> products;
  final int places;

  static const double _size = 14;
  static const double _line = 1.35;

  /// Three names stand beside each other, and letters larger still would leave no more than their beginnings.
  static TextScaler _scalerIn(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15);

  static int _linesIn(BuildContext context, int places) =>
      2 + (places > 2 ? 1 : 0) + (hasLargeLetters(context) ? 1 : 0);

  static double heightOf(BuildContext context, {required int places}) =>
      _scalerIn(context).scale(_size) * _line * _linesIn(context, places) + 22;

  @override
  Widget build(BuildContext context) => SideBySide(
        alignment: CrossAxisAlignment.center,
        [
          for (var at = 0; at < places; at++)
            if (products.elementAtOrNull(at) case final product?)
              _name(context, product)
            else
              const SizedBox.shrink(),
        ],
      );

  Widget _name(BuildContext context, Product product) {
    final name = withoutMaker(product.name ?? '', product.brand?.name ?? '');

    final style = textBold.copyWith(
        fontSize: _size,
        height: _line,
        color: LavkooLook.of(context).palette.text);

    return WayToProduct(product,
        tag: CompareCard.tagOf(product),
        child: LavkooWholeWords(Text(name,
            maxLines: _linesIn(context, places),
            textScaler: _scalerIn(context),
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            textDirection: directionOf(name),
            strutStyle: exactLines(style),
            style: style)));
  }
}

/// What the products are compared by, one line under the other. What is not alike is written strongly, and a thing nothing is known of for
/// any of them is left out.
class ComparedBy extends StatelessWidget {
  const ComparedBy(this.products,
      {super.key, required this.places, required this.attributes});

  final List<Product> products;
  final int places;
  final List<AttributeModel> attributes;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _line('price', _priceOf, (product, _) => _Price(product), context),
          _line(
              'availability',
              (context, product) => getTranslated(
                  ProductWidget.isSoldOut(product)
                      ? 'out_of_stock'
                      : 'in_stock',
                  context),
              null,
              context),
          _line(
              'color',
              (_, product) => product.colors
                  ?.map((colour) => colour.name ?? colour.code)
                  .join(' '),
              (product, _) => _Colours(product.colors!),
              context),
          for (final attribute in attributes)
            _line(null, (_, product) => _choicesOf(product, attribute.name),
                null, context,
                name: attribute.name),
          _line('brand_of_the_product', (_, product) => product.brand?.name,
              null, context),
          _line(
              'ratings',
              (_, product) => _averageOf(product),
              (product, isStrong) => _Rating(product, isStrong: isStrong),
              context),
          _Line(
            getTranslated('add_to_cart', context)!,
            [for (final product in products) _Order(product)],
            places: places,
          ),
        ],
      );

  static String? _averageOf(Product product) =>
      product.averageRating?.toStringAsFixed(1);

  /// One line, or nothing where none of the products has an answer to it.
  Widget _line(
    String? word,
    String? Function(BuildContext context, Product product) answerOf,
    Widget Function(Product product, bool isStrong)? drawn,
    BuildContext context, {
    String? name,
  }) {
    final answers = [
      for (final product in products)
        switch (answerOf(context, product)?.trim()) {
          final answer? when answer.isNotEmpty => answer,
          _ => null,
        }
    ];
    if (answers.nonNulls.isEmpty) return const SizedBox.shrink();
    final isStrong = answers.length < 2 || answers.toSet().length > 1;

    return _Line(
      word == null ? name ?? '' : getTranslated(word, context)!,
      [
        for (final (at, answer) in answers.indexed)
          if (answer == null)
            _Words(getTranslated('not_stated', context)!, isStrong: false)
          else
            drawn?.call(products[at], isStrong) ??
                _Words(answer, isStrong: isStrong)
      ],
      places: places,
    );
  }

  static String? _priceOf(BuildContext context, Product product) =>
      ProductWidget.sellingPrice(context, product);

  static String? _choicesOf(Product product, String? attribute) =>
      product.choiceOptions
          ?.where((option) => option.title == attribute)
          .firstOrNull
          ?.options
          ?.map((option) => keptApart(option.trim()))
          .join('\n');
}

/// The name of a line, and what each product answers to it.
class _Line extends StatelessWidget {
  const _Line(this.name, this.answers, {required this.places});

  final String name;
  final List<Widget> answers;
  final int places;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: SideBySide.outside + SideBySide.inside),
          child: Row(children: [
            Semantics(
              header: true,
              child: Text(name,
                  style: textMedium.copyWith(
                      fontSize: 13,
                      height: 1.4,
                      color: look.palette.mutedText)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Divider(height: 1, color: look.garden.line)),
          ]),
        ),
        const SizedBox(height: 10),
        SideBySide(alignment: CrossAxisAlignment.center, [
          for (var at = 0; at < places; at++)
            Center(child: answers.elementAtOrNull(at)),
        ]),
      ]),
    );
  }
}

class _Words extends StatelessWidget {
  const _Words(this.words, {required this.isStrong});

  final String words;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    final style = (isStrong ? textBold : textRegular).copyWith(
        fontSize: 15,
        height: 1.5,
        color: isStrong ? palette.text : palette.mutedText);

    return LavkooWholeWords(Text(words,
        textAlign: TextAlign.center,
        textDirection: directionOf(words),
        strutStyle: exactLines(style),
        style: style));
  }
}

class _Price extends StatelessWidget {
  const _Price(this.product);

  final Product product;

  @override
  Widget build(BuildContext context) {
    final saving = ProductWidget.savingOf(product);

    return Column(children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: LavkooMoney(ProductWidget.sellingPrice(context, product),
            size: 21, color: LavkooLook.of(context).palette.primary),
      ),
      if (saving != null) ...[
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(children: [
            LavkooFormerPrice(
                PriceConverter.convertPrice(context, product.unitPrice)),
            const SizedBox(width: 6),
            LavkooSaving(saving),
          ]),
        ),
      ],
    ]);
  }
}

class _Colours extends StatelessWidget {
  const _Colours(this.colours);

  final List<ProductColors> colours;

  static const double _size = 32;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        children: [
          for (final colour in colours)
            Semantics(
              label: colour.name,
              child: CustomPaint(
                size: const Size.square(_size),
                painter: PanOfColour(ShadePan.colourOf(colour.code),
                    look: LavkooLook.of(context)),
              ),
            ),
        ],
      );
}

class _Rating extends StatelessWidget {
  const _Rating(this.product, {required this.isStrong});

  final Product product;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.star_rounded, size: 19, color: look.garden.sand),
      const SizedBox(width: 4),
      Flexible(
        child: _Words(
            '${keptApart(ComparedBy._averageOf(product)!)} '
            '${keptApart('(${product.reviewCount ?? 0})')}',
            isStrong: isStrong),
      ),
    ]);
  }
}

/// Puts the one that was decided for into the basket.
class _Order extends StatefulWidget {
  const _Order(this.product);

  final Product product;

  @override
  State<_Order> createState() => _OrderState();
}

class _OrderState extends State<_Order> {
  final _button = GlobalKey();

  @override
  Widget build(BuildContext context) =>
      OrderRoundButton(key: _button, product: widget.product, photo: _button);
}
