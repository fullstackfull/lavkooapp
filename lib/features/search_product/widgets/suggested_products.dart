import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/search_product/domain/models/suggested_product.dart';
import 'package:syriapharmacy/helper/debounce_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/product_photo.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The products whose names answer to what is being written, each with its photograph and its price as soon as those are there.
class SuggestedProducts extends StatefulWidget {
  const SuggestedProducts({
    super.key,
    required this.written,
    required this.onTake,
    this.onLookFor,
  });

  final String written;
  final void Function(SuggestedProduct product, {String? photoTag}) onTake;

  /// Asks for everything that answers to a name. Without it the names are only taken.
  final ValueChanged<String>? onLookFor;

  @override
  State<SuggestedProducts> createState() => _SuggestedProductsState();
}

class _SuggestedProductsState extends State<SuggestedProducts> {
  final _pause = DebounceHelper(milliseconds: 220);

  List<SuggestedProduct> _names = const [];
  Map<int, Product> _products = const {};

  /// What [_names] answer to, null before the first answer.
  String? _answered;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void didUpdateWidget(SuggestedProducts old) {
    super.didUpdateWidget(old);
    if (old.written != widget.written) _pause.run(_ask);
  }

  @override
  void dispose() {
    _pause.dispose();
    super.dispose();
  }

  /// The names come first, and what they look like after them.
  Future<void> _ask() async {
    if (!mounted) return;
    final search = context.read<SearchProductController>();
    final written = widget.written;
    final names = await search.namesLike(written);
    if (!mounted || written != widget.written) return;
    setState(() {
      _answered = written;
      _names = names;
    });
    final unknown = [
      for (final one in names)
        if (!_products.containsKey(one.id)) one.id
    ];
    final products = await search.productsBehind(unknown);
    if (!mounted || products.isEmpty) return;
    setState(() => _products = {..._products, ...products});
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (widget.onLookFor case final lookFor?)
          _Everything(widget.written, onTap: () => lookFor(widget.written)),
        for (final one in _names)
          _Suggestion(
            one,
            key: ValueKey(one.id),
            written: widget.written,
            product: _products[one.id],
            onTake: widget.onTake,
            onLookFor: widget.onLookFor,
          ),
        if (_names.isEmpty && _answered == widget.written)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
            child: Text(getTranslated('no_name_like_that', context)!,
                style: textRegular.copyWith(
                    fontSize: 15, color: palette.mutedText)),
          ),
      ]),
    );
  }
}

/// The first line under the field: everything the shop has for these words.
class _Everything extends StatelessWidget {
  const _Everything(this.written, {required this.onTap});

  final String written;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooPress(
      outline: RoundOutline.all(20),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(children: [
            SizedBox(
              width: _Suggestion.photoWidth,
              child: Icon(Icons.search_rounded,
                  size: 22, color: look.garden.sandText),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                getTranslated('everything_for', context)!
                    .replaceFirst('{words}', keptApart(written)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textBold.copyWith(
                    fontSize: 16, height: 1.4, color: look.palette.text),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Suggestion extends StatelessWidget {
  const _Suggestion(
    this.one, {
    super.key,
    required this.written,
    required this.product,
    required this.onTake,
    required this.onLookFor,
  });

  final SuggestedProduct one;
  final String written;
  final Product? product;
  final void Function(SuggestedProduct product, {String? photoTag}) onTake;
  final ValueChanged<String>? onLookFor;

  static const double photoWidth = 52;
  static const double _photoHeight = 62;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final tag = 'suggested-${one.id}';
    final name = textRegular.copyWith(
        fontSize: 15, height: 1.35, color: palette.mutedText);

    return LavkooPress(
      outline: RoundOutline.all(20),
      onTap: () => onTake(one, photoTag: product == null ? null : tag),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 7, 4, 7),
        child: Row(children: [
          SizedBox(
            width: photoWidth,
            height: _photoHeight,
            child: product == null
                ? const LavkooBones(
                    child: LavkooBone(outline: NicheOutline(foot: 12)))
                : LavkooWindow(
                    outline: const NicheOutline(foot: 12),
                    child: SharedPhoto(
                      tag: tag,
                      child: CustomImageWidget(
                          image: product?.thumbnailFullUrl?.path ?? '',
                          fit: BoxFit.cover,
                          drawnWidth: photoWidth),
                    ),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LavkooName(
                  one.name,
                  style: name,
                  found: written,
                  foundStyle:
                      textBold.copyWith(fontSize: 15, color: palette.text),
                ),
                if (product case final product?)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: _Price(product),
                  ),
              ],
            ),
          ),
          if (onLookFor case final lookFor?)
            IconButton(
              tooltip: getTranslated('everything_for', context)!
                  .replaceFirst('{words}', one.name),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(Icons.manage_search_rounded,
                  size: 23, color: palette.mutedText),
              onPressed: () => lookFor(one.name),
            ),
        ]),
      ),
    );
  }
}

class _Price extends StatelessWidget {
  const _Price(this.product);

  final Product product;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    if (ProductWidget.isSoldOut(product)) {
      return Text(getTranslated('out_of_stock', context)!,
          style: textMedium.copyWith(fontSize: 14, color: palette.mutedText));
    }

    return Row(children: [
      Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: LavkooMoney(ProductWidget.sellingPrice(context, product),
              size: 17, color: palette.primary),
        ),
      ),
      if (ProductWidget.savingOf(product) case final saving?) ...[
        const SizedBox(width: 10),
        LavkooSaving(saving),
      ],
    ]);
  }
}
