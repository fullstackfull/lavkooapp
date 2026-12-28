import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/compare/controllers/compare_controller.dart';
import 'package:syriapharmacy/features/search_product/widgets/partial_matched_widget.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/compare/widgets/remove_compare_list_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/compare/widgets/custom_top_sheet_widget.dart';
import 'package:provider/provider.dart';

class CompareProductScreen extends StatefulWidget {
  const CompareProductScreen({super.key});

  @override
  State<CompareProductScreen> createState() => _CompareProductScreenState();
}

class _CompareProductScreenState extends State<CompareProductScreen> {
  @override
  void initState() {
    Provider.of<CompareController>(context, listen: false).getCompareList();
    Provider.of<CompareController>(context, listen: false).getAttributeList();
    super.initState();
  }

  static const int _most = 3;

  @override
  Widget build(BuildContext context) {
    final compare = context.watch<CompareController>();
    final kept = (compare.compareModel?.compareLists ?? const []).take(_most);
    final columns = <(Product?, int?)>[
      for (final one in kept)
        if (one.product != null) (one.product, one.id),
    ];
    // There is always a place for one more, until there is no room for it, and never less than two: a thing is compared with another.
    while (columns.length < 2 ||
        (columns.length < _most && columns.last.$1 != null)) {
      columns.add((null, null));
    }

    return LavkooPage(
      title: getTranslated('compare_list', context)!,
      keepsKeyboardOver: true,
      actions: [
        if (kept.isNotEmpty)
          LavkooRoundButton(
              icon: Icons.delete_sweep_outlined,
              label: getTranslated('clear_all', context)!,
              onTap: () => showModalBottomSheet(
                  context: context,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const RemoveFromCompareListBottomSheet())),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  IntrinsicHeight(
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (index, column) in columns.indexed) ...[
                            if (index > 0) const SizedBox(width: 10),
                            Expanded(
                              child: column.$1 == null
                                  ? const _EmptyPlace()
                                  : CompareCard(
                                      product: column.$1,
                                      compareId: column.$2),
                            ),
                          ],
                        ]),
                  ),
                  if (kept.isNotEmpty) ...[
                    const SizedBox(height: 18),
                  _Row('price', [
                    for (final column in columns)
                      switch (column.$1) {
                        null => null,
                        final product => _Words(
                            PriceConverter.convertPrice(
                                context, product.unitPrice),
                            isStrong: true),
                      },
                  ]),
                  _Row('color', [
                    for (final column in columns)
                      switch (column.$1) {
                        null => null,
                        final product when product.colors?.isNotEmpty ?? false =>
                          _Colours(product.colors!),
                        _ => _Words(getTranslated('no_color', context)!),
                      },
                  ]),
                  for (final attribute in compare.attributeList ?? const [])
                    _Row(null, name: attribute.name, [
                      for (final column in columns)
                        switch (column.$1) {
                          null => null,
                          final product => _Words(product.choiceOptions
                                  ?.where((option) =>
                                      option.title == attribute.name)
                                  .firstOrNull
                                  ?.options
                                  ?.map((option) =>
                                      '\u2068${option.trim()}\u2069')
                                  .join('، ') ??
                              '—'),
                        },
                    ]),
                  _Row('brand', [
                    for (final column in columns)
                      switch (column.$1) {
                        null => null,
                        final product => _Words(product.brand?.name ?? '—'),
                      },
                  ]),
                  _Row('ratings', [
                    for (final column in columns)
                      switch (column.$1) {
                        null => null,
                        final product => _Stars(product),
                      },
                  ]),
                  ],
                ]),
          ),
        ),
      ],
    );
  }
}

/// Finds a product for a place of the comparison: for an empty one, or instead of the one that stands there.
void _find(BuildContext context, {int? compareId}) {
  showCustomTopSheetWidget(context,
      widget: Align(
        alignment: Alignment.topCenter,
        child: Material(
          color: LavkooLook.of(context).palette.background,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: SearchSuggestion(fromCompare: true, id: compareId),
            ),
          ),
        ),
      ));
}

class CompareCard extends StatelessWidget {
  const CompareCard({super.key, required this.product, this.compareId});

  final Product? product;
  final int? compareId;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final product = this.product!;

    return LavkooPanel(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(8),
      onTap: () => RouterHelper.getProductDetailsRoute(
          action: RouteAction.push, productId: product.id, slug: product.slug),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AspectRatio(
          aspectRatio: 1,
          child: ClipRRect(
            borderRadius: look.innerCorners,
            child: CustomImageWidget(
                image: '${product.thumbnailFullUrl?.path}', fit: BoxFit.cover),
          ),
        ),
        const SizedBox(height: 8),
        // Room for three lines under every picture, so that what can be done with each product stands on one line.
        ConstrainedBox(
          constraints: BoxConstraints(
              minHeight: MediaQuery.textScalerOf(context).scale(13) * 1.45 * 3),
          child: Text(product.name ?? '',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: textBold.copyWith(
                  fontSize: 13, height: 1.45, color: palette.text)),
        ),
        const SizedBox(height: 6),
        Wrap(alignment: WrapAlignment.spaceBetween, children: [
          _Act(
              icon: Icons.swap_horiz_rounded,
              label: getTranslated('search_product', context)!,
              onTap: () => _find(context, compareId: compareId)),
          _Act(
              icon: Icons.close_rounded,
              label: getTranslated('remove', context)!,
              onTap: () =>
                  Provider.of<CompareController>(context, listen: false)
                      .addCompareList(product.id!)),
        ]),
      ]),
    );
  }
}

class _Act extends StatelessWidget {
  const _Act({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: label,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      padding: EdgeInsets.zero,
      icon: Icon(icon,
          size: 20, color: LavkooLook.of(context).palette.mutedText),
    );
  }
}

class _EmptyPlace extends StatelessWidget {
  const _EmptyPlace();

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Material(
      color: palette.surfaceAlt,
      shape: RoundedRectangleBorder(
          borderRadius: look.cardCorners,
          side: BorderSide(color: palette.border, width: 1.5)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _find(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 190),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const LavkooMark(icon: Icons.add_rounded, size: 48),
              const SizedBox(height: 12),
              Text(getTranslated('compare_add', context)!,
                  textAlign: TextAlign.center,
                  style: textBold.copyWith(
                      fontSize: 13, height: 1.5, color: palette.text)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// One thing the products are compared by: its name over the whole width, and under it what each of them has.
class _Row extends StatelessWidget {
  const _Row(this.word, this.cells, {this.name});

  final String? word;
  final String? name;
  final List<Widget?> cells;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final word = this.word;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DecoratedBox(
        decoration: PaneDecoration.of(look),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(word == null ? name ?? '' : getTranslated(word, context)!,
                    style: textMedium.copyWith(
                        fontSize: 12.5, color: palette.mutedText)),
                const SizedBox(height: 8),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final (index, cell) in cells.indexed) ...[
                    if (index > 0) const SizedBox(width: 10),
                    Expanded(child: cell ?? const SizedBox.shrink()),
                  ],
                ]),
              ]),
        ),
      ),
    );
  }
}

class _Words extends StatelessWidget {
  const _Words(this.words, {this.isStrong = false});

  final String words;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    return Text(words,
        style: (isStrong ? textBold : textRegular).copyWith(
            fontSize: isStrong ? 15 : 14,
            height: 1.5,
            color: LavkooLook.of(context).palette.text));
  }
}

class _Colours extends StatelessWidget {
  const _Colours(this.colours);

  final List<ProductColors> colours;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 6, runSpacing: 6, children: [
      for (final colour in colours)
        Semantics(
          label: colour.name,
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
                color:
                    Color(int.parse('0xff${colour.code!.substring(1, 7)}')),
                shape: BoxShape.circle,
                border: Border.all(
                    color: LavkooLook.of(context).palette.border)),
          ),
        ),
    ]);
  }
}

class _Stars extends StatelessWidget {
  const _Stars(this.product);

  final Product product;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final average = product.averageRating;
    if (average == null) return const _Words('—');

    return Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
      Icon(Icons.star_rounded, color: BrandColors.star, size: 18),
      const SizedBox(width: 3),
      Text(average.toStringAsFixed(1),
          style: textBold.copyWith(fontSize: 14, color: palette.text)),
      const SizedBox(width: 3),
      Text('(${product.reviewCount ?? 0})',
          style:
              textRegular.copyWith(fontSize: 13, color: palette.mutedText)),
    ]);
  }
}
