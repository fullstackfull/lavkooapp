import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/choice_price.dart';
import 'package:syriapharmacy/features/product_details/widgets/every_shade_sheet.dart';
import 'package:syriapharmacy/features/product_details/widgets/shade_pan.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// All a product comes in, each to be chosen in its place: its shades, its options, its files. Its
/// page and the sheet a card opens show the same.
class ProductKinds extends StatelessWidget {
  const ProductKinds({super.key, required this.product});

  final ProductDetailsModel product;

  static bool isOneOf(ProductDetailsModel product) {
    final choice = ProductChoice(product);
    return choice.colour != null ||
        (product.choiceOptions ?? const []).isNotEmpty ||
        choice.files.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final details = context.watch<ProductDetailsController>();
    final choice = details.choiceOf(product);
    final kinds = [
      if (choice.colour != null)
        _Shades(choice: choice, onChoose: (shade) => _shade(context, shade)),
      for (final (at, option) in (product.choiceOptions ?? const []).indexed)
        _Kind(name: (option.title ?? '').toCapitalized(), children: [
          for (final (index, words) in (option.options ?? const []).indexed)
            _option(context, choice, at: at, index: index, words: words),
        ]),
      for (final (at, (type, files)) in choice.files.indexed)
        _Kind(name: type.toCapitalized(), children: [
          for (final (index, extension) in files.indexed)
            LavkooChip(
              extension.trim(),
              isOn: choice.fileType == at && choice.file == index,
              onTap: () => _file(context, at, index),
            ),
        ]),
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (index, kind) in kinds.indexed) ...[
        if (index > 0) const SizedBox(height: 20),
        kind,
      ],
    ]);
  }

  Widget _option(BuildContext context, ProductChoice choice,
      {required int at, required int index, required String words}) {
    final other = _with(choice, at, index);
    final hasPrice = LavkooLook.of(context).components.pricesOptions &&
        (product.variation?.isNotEmpty ?? false) &&
        other.isOffered;

    return LavkooChip(
      words.trim(),
      note: hasPrice ? Text(writtenPriceOf(context, other)) : null,
      isOn: choice.options[at] == index,
      isGone: other.isGone || !other.isOffered,
      onTap: () => _choose(
          context,
          other,
          (details, quantity) =>
              details.setCartVariationIndex(quantity, at, index, context)),
    );
  }

  ProductChoice _with(ProductChoice choice, int at, int option) =>
      choice.copyWith(options: [...choice.options]..[at] = option);

  void _shade(BuildContext context, int shade) => _choose(
      context,
      context
          .read<ProductDetailsController>()
          .choiceOf(product)
          .copyWith(shade: shade),
      (details, quantity) =>
          details.setCartVariantIndex(quantity, shade, context));

  void _file(BuildContext context, int type, int file) => _choose(
      context,
      context
          .read<ProductDetailsController>()
          .choiceOf(product)
          .copyWith(fileType: type, file: file),
      (details, quantity) =>
          details.setDigitalVariationIndex(quantity, type, file, context));

  /// Another kind is counted as the basket has it already, or from the fewest.
  void _choose(BuildContext context, ProductChoice other,
      void Function(ProductDetailsController details, int quantity) take) {
    final details = context.read<ProductDetailsController>()..chooseOf(product);
    take(details, other.startIn(context.read<CartController>().cartList));
  }
}

/// One thing the product differs in, and what it can be.
class _Kind extends StatelessWidget {
  const _Kind({required this.name, required this.children});

  final String name;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _KindName(name),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: children),
      ]);
}

class _KindName extends StatelessWidget {
  const _KindName(this.name, {this.chosen});

  final String name;
  final String? chosen;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Row(children: [
      Text(name,
          style: textMedium.copyWith(fontSize: 14, color: palette.mutedText)),
      if (chosen case final chosen?) ...[
        const SizedBox(width: 8),
        Expanded(
          child: Text(chosen,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textBold.copyWith(fontSize: 15, color: palette.text)),
        ),
      ],
    ]);
  }
}

/// The shades as pans of colour: all of them, or where the look asks for a line as many as there is
/// room for and how many more there are.
class _Shades extends StatelessWidget {
  const _Shades({required this.choice, required this.onChoose});

  final ProductChoice choice;
  final ValueChanged<int> onChoose;

  static const double _more = 64;
  static const double _between = 4;

  List<ColorModel> get _colours => choice.product.colors!;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _KindName(getTranslated('color', context) ?? '',
            chosen: choice.colour?.name),
        const SizedBox(height: 6),
        if (LavkooLook.of(context).components.listsShades)
          LayoutBuilder(
              builder: (context, room) => _line(context, room.maxWidth))
        else
          Wrap(spacing: _between, runSpacing: _between, children: [
            for (var shade = 0; shade < _colours.length; shade++) _pan(shade),
          ]),
      ]);

  /// The chosen one always takes a place on the line.
  Widget _line(BuildContext context, double room) {
    const pan = ShadePan.size + _between;
    final isWhole = _colours.length * pan <= room;
    final fit = isWhole
        ? _colours.length
        : ((room - _more) ~/ pan).clamp(1, _colours.length);

    return Row(children: [
      for (var place = 0; place < fit; place++) ...[
        _pan(place == fit - 1 && choice.shade >= fit ? choice.shade : place),
        const SizedBox(width: _between),
      ],
      if (!isWhole) _rest(context, _colours.length - fit),
    ]);
  }

  Widget _pan(int shade) {
    final other = choice.copyWith(shade: shade);

    return ShadePan(
      shade: _colours[shade],
      isChosen: shade == choice.shade,
      isGone: other.isGone || !other.isOffered,
      onTap: () => onChoose(shade),
    );
  }

  Widget _rest(BuildContext context, int count) {
    final look = LavkooLook.of(context);

    return LavkooPress(
      onTap: () async {
        final chosen = await EveryShadeSheet.open(context, choice: choice);
        if (chosen != null) onChoose(chosen);
      },
      outline: RoundOutline.all(22),
      label: getTranslated('see_all_shades', context),
      child: Container(
        constraints: const BoxConstraints(minWidth: 52, minHeight: 44),
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: look.garden.fill,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: look.garden.strongLine)),
        child: Text('+$count',
            textDirection: TextDirection.ltr,
            style: textBold.copyWith(fontSize: 14, color: look.palette.text)),
      ),
    );
  }
}
