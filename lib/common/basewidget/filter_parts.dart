import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/features/search_product/domain/models/author_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// One question of a filter, with its answers beside each other. A long row of answers opens when it is asked to; what was taken is always seen.
class FilterPart extends StatefulWidget {
  const FilterPart(
      {super.key, required this.title, required this.answers, this.head});

  final String title;
  final Widget? head;
  final List<(String label, bool isOn, VoidCallback onTap)> answers;

  static const int _first = 12;

  @override
  State<FilterPart> createState() => _FilterPartState();
}

class _FilterPartState extends State<FilterPart> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final isLong = widget.answers.length > FilterPart._first;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          header: true,
          child: Text(widget.title,
              style: textBold.copyWith(fontSize: 16, color: palette.text)),
        ),
        const SizedBox(height: 10),
        if (widget.head case final head?) ...[
          head,
          const SizedBox(height: 10),
        ],
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (index, answer) in widget.answers.indexed)
            if (_isOpen || index < FilterPart._first || answer.$2)
              LavkooChip(answer.$1, isOn: answer.$2, onTap: answer.$3),
        ]),
        if (isLong)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => setState(() => _isOpen = !_isOpen),
              child: Text(
                  getTranslated(_isOpen ? 'see_less' : 'see_more', context)!,
                  style:
                      textBold.copyWith(fontSize: 14, color: palette.accent)),
            ),
          ),
      ]),
    );
  }
}

/// Everything the products of a page can be narrowed by: their kind, category, brand, author and publisher. A question without answers is
/// not asked.
class FilterParts extends StatelessWidget {
  const FilterParts({
    super.key,
    required this.categories,
    required this.authors,
    required this.publishers,
    required this.fromShop,
  });

  final List<CategoryModel> categories;
  final List<AuthorModel> authors;
  final List<AuthorModel> publishers;
  final bool fromShop;

  static const List<String> _kinds = <String>[
    'all_product_search',
    'physical',
    'digital',
  ];

  @override
  Widget build(BuildContext context) {
    final search = context.watch<SearchProductController>();
    final category = context.watch<CategoryController>();
    final brand = context.watch<BrandController>();
    final kind = search.productTypeIndex;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (Provider.of<SplashController>(context, listen: false)
              .configModel
              ?.digitalProductSetting ==
          '1')
        FilterPart(title: getTranslated('product_type', context)!, answers: [
          for (final (index, name) in _kinds.indexed)
            (
              getTranslated(name, context)!,
              kind == index,
              () => search.setProductTypeIndex(index, true)
            ),
        ]),
      if (categories.isNotEmpty)
        FilterPart(title: getTranslated('CATEGORY', context) ?? '', answers: [
          for (final (index, one) in categories.indexed)
            (
              one.name ?? '',
              one.isSelected ?? false,
              () => category.checkedToggleCategory(index)
            ),
        ]),
      for (final (index, one) in categories.indexed)
        if ((one.isSelected ?? false) &&
            (one.subCategories?.isNotEmpty ?? false))
          FilterPart(title: one.name ?? '', answers: [
            for (final (under, part) in one.subCategories!.indexed)
              (
                part.name ?? '',
                part.isSelected ?? false,
                () => category.checkedToggleSubCategory(index, under)
              ),
          ]),
      if ((kind == 0 || kind == 1) && brand.brandList.isNotEmpty)
        FilterPart(title: getTranslated('brand', context) ?? '', answers: [
          for (final (index, one) in brand.brandList.indexed)
            (
              one.name ?? '',
              one.checked ?? false,
              () => brand.checkedToggleBrand(index)
            ),
        ]),
      if (authors.isNotEmpty && (kind == 0 || kind == 2))
        FilterPart(
          title: getTranslated('author_creator_artist', context) ?? '',
          head: _FindAName(
              names: authors,
              hint: 'search_by_author',
              onFound: (index) => search.checkedToggleAuthors(index, fromShop)),
          answers: [
            for (final (index, one) in authors.indexed)
              (
                one.name ?? '',
                one.isChecked ?? false,
                () => search.checkedToggleAuthors(index, fromShop)
              ),
          ],
        ),
      if (publishers.isNotEmpty && (kind == 0 || kind == 2))
        FilterPart(
          title: getTranslated('publishing_house', context) ?? '',
          head: _FindAName(
              names: publishers,
              hint: 'search_by_publishing_house',
              onFound: (index) =>
                  search.checkedTogglePublishingHouse(index, fromShop)),
          answers: [
            for (final (index, one) in publishers.indexed)
              (
                one.name ?? '',
                one.isChecked ?? false,
                () => search.checkedTogglePublishingHouse(index, fromShop)
              ),
          ],
        ),
    ]);
  }
}

class _FindAName extends StatelessWidget {
  const _FindAName(
      {required this.names, required this.hint, required this.onFound});

  final List<AuthorModel> names;
  final String hint;
  final ValueChanged<int> onFound;

  @override
  Widget build(BuildContext context) {
    return Autocomplete<int>(
      optionsBuilder: (value) {
        final written = value.text.toLowerCase();
        if (written.isEmpty) return const Iterable<int>.empty();
        return Iterable<int>.generate(names.length).where((index) =>
            (names[index].name ?? '').toLowerCase().contains(written));
      },
      displayStringForOption: (index) => names[index].name ?? '',
      onSelected: onFound,
      fieldViewBuilder: (context, controller, node, onComplete) =>
          LavkooSearchField(
              controller: controller,
              focusNode: node,
              hint: getTranslated(hint, context)!,
              onSearch: (_) => onComplete()),
    );
  }
}

/// Takes back everything a filter holds.
class FilterReset extends StatelessWidget {
  const FilterReset({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(Icons.restart_alt_rounded, size: 20, color: palette.accent),
      label: Text(getTranslated('reset', context)!,
          style: textBold.copyWith(fontSize: 14, color: palette.accent)),
    );
  }
}
