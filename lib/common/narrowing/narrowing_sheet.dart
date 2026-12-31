import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/narrowing/further_questions.dart';
import 'package:syriapharmacy/common/narrowing/narrowing.dart';
import 'package:syriapharmacy/common/narrowing/price_road.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/features/brand/domain/models/brand_model.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/shade_pan.dart';
import 'package:syriapharmacy/features/search_product/domain/models/author_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_grows.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Asks what a list is to be narrowed by and how it is to stand in order. Answers null when the reader goes away without an answer.
Future<Narrowing?> askForNarrowing(
  BuildContext context, {
  required Narrowing now,
  required NarrowingOffer Function(BuildContext context) offer,
}) =>
    showModalBottomSheet<Narrowing>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => NarrowingSheet(now: now, offer: offer),
    );

String starsWritten(BuildContext context, int least) =>
    getTranslated('from_so_many_stars', context)!.replaceFirst('%s', '$least');

/// Every question a list can be narrowed by, one line each and answered by what it is about: a department by its niche, a brand by its mark,
/// a price by a piece of road. Nothing is asked of the shop before the button is pressed.
class NarrowingSheet extends StatefulWidget {
  const NarrowingSheet({super.key, required this.now, required this.offer});

  final Narrowing now;

  /// Asked again whenever something of it arrives.
  final NarrowingOffer Function(BuildContext context) offer;

  @override
  State<NarrowingSheet> createState() => _NarrowingSheetState();
}

class _NarrowingSheetState extends State<NarrowingSheet> {
  late Narrowing _draft = widget.now;

  void _ask(Narrowing draft) => setState(() => _draft = draft);

  @override
  Widget build(BuildContext context) {
    final offer = widget.offer(context);
    final isOfThings = _draft.kind != ProductKind.digital;
    final isOfBooks = _draft.kind != ProductKind.physical;
    final before = widget.now;

    return LavkooSheet(
      title:
          getTranslated(offer.hasOrder ? 'sort_and_filter' : 'filter', context),
      trailing: _TakeBack(
          isThere: !_draft.isNone, onTap: () => _ask(const Narrowing())),
      action: CustomButton(
        buttonText: getTranslated('show_results', context),
        onTap: () => Navigator.pop(context, _draft.settled),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (offer.hasOrder)
          _Question(
            'sort',
            child: _Orders(_draft.order,
                onTake: (order) => _ask(_draft.inOrder(order))),
          ),
        if (offer.hasPrices)
          _Question(
            'price',
            answer: _draft.hasPrices
                ? pricesWritten(
                    context, _draft.settled.least, _draft.settled.most)
                : null,
            child: PriceRoad(
              least: _draft.least,
              most: _draft.most,
              lowest: offer.lowest,
              highest: offer.highest,
              onChange: (least, most) => _ask(_draft.between(least, most)),
            ),
          ),
        if (offer.hasKinds)
          _Question(
            'product_type',
            child: LavkooSegments(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              labels: [
                for (final kind in ProductKind.values)
                  getTranslated(kind.words, context)!
              ],
              index: _draft.kind.index,
              onSelect: (at) => _ask(_draft.ofKind(ProductKind.values[at])),
            ),
          ),
        if (offer.further.inStock || offer.further.onOffer)
          _Question(
            'availability',
            child: _Chips([
              if (offer.further.inStock)
                LavkooChip(getTranslated('only_in_stock', context)!,
                    isOn: _draft.isInStock,
                    onTap: () => _ask(_draft.inStock(!_draft.isInStock))),
              if (offer.further.onOffer)
                LavkooChip(getTranslated('only_on_offer', context)!,
                    isOn: _draft.isOnOffer,
                    onTap: () => _ask(_draft.onOffer(!_draft.isOnOffer))),
            ]),
          ),
        if (offer.further.stars.isNotEmpty)
          _Question(
            'rating',
            child: _Chips([
              for (final least in offer.further.stars)
                LavkooChip(starsWritten(context, least),
                    isOn: _draft.stars == least,
                    onTap: () => _ask(_draft.fromStars(least))),
            ]),
          ),
        if (offer.categories.isNotEmpty)
          _Question(
            'CATEGORY',
            answer: _told([
              for (final category in _draft.categories) category.name,
            ]),
            child: _Departments(
              all: _chosenFirst(
                  offer.categories, before.categories, (one) => one.id),
              draft: _draft,
              onAsk: _ask,
            ),
          ),
        if (isOfThings && offer.brands.isNotEmpty)
          _Question(
            'brand',
            answer: _told([for (final brand in _draft.brands) brand.name]),
            child: _Among<BrandModel>(
              all: _chosenFirst(offer.brands, before.brands, (one) => one.id),
              nameOf: (brand) => brand.name ?? '',
              hint: 'search_by_brand',
              builder: (found) => _Makers(
                found,
                chosen: _draft.brands,
                onTurn: (brand) => _ask(_draft.turningBrand(brand)),
              ),
            ),
          ),
        for (final (:name, :marks) in offer.further.groups)
          _Question(
            'shade',
            words: name,
            answer: _told([
              for (final mark in _draft.marks)
                if (marks.contains(mark)) mark.name
            ]),
            child: _Among<NarrowingMark>(
              all: _chosenFirst(marks, before.marks, (one) => one.hashCode),
              nameOf: (mark) => mark.name,
              hint: 'search_in_the_list',
              builder: (found) => _Marks(
                found,
                chosen: _draft.marks,
                onTurn: (mark) => _ask(_draft.turningMark(mark)),
              ),
            ),
          ),
        if (isOfBooks && offer.authors.isNotEmpty)
          _Question(
            'author_creator_artist',
            answer: _told([for (final author in _draft.authors) author.name]),
            child: _Among<AuthorModel>(
              all: _chosenFirst(offer.authors, before.authors, (one) => one.id),
              nameOf: (author) => author.name ?? '',
              hint: 'search_by_author',
              builder: (found) => _Names(
                found,
                chosen: _draft.authors,
                onTurn: (author) => _ask(_draft.turningAuthor(author)),
              ),
            ),
          ),
        if (isOfBooks && offer.houses.isNotEmpty)
          _Question(
            'publishing_house',
            answer: _told([for (final house in _draft.houses) house.name]),
            child: _Among<AuthorModel>(
              all: _chosenFirst(offer.houses, before.houses, (one) => one.id),
              nameOf: (house) => house.name ?? '',
              hint: 'search_by_publishing_house',
              builder: (found) => _Names(
                found,
                chosen: _draft.houses,
                onTurn: (house) => _ask(_draft.turningHouse(house)),
              ),
            ),
          ),
      ]),
    );
  }

  /// The first of what was chosen, and how many more there are.
  static String? _told(List<String?> names) => names.isEmpty
      ? null
      : names.length == 1
          ? names.first
          : '${keptApart(names.first ?? '')} \u2066+${names.length - 1}\u2069';

  /// What was chosen when the sheet opened stands where it is seen at once. Nothing changes its place while the sheet is open.
  static List<T> _chosenFirst<T>(
      List<T> all, List<T> chosen, int? Function(T) idOf) {
    final ids = {for (final one in chosen) idOf(one)};

    return ids.isEmpty
        ? all
        : [
            for (final one in all)
              if (ids.contains(idOf(one))) one,
            for (final one in all)
              if (!ids.contains(idOf(one))) one,
          ];
  }
}

/// Takes back everything that was chosen. It keeps its place while there is nothing to take back.
class _TakeBack extends StatelessWidget {
  const _TakeBack({required this.isThere, required this.onTap});

  final bool isThere;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        excluding: !isThere,
        child: AnimatedOpacity(
          opacity: isThere ? 1 : 0,
          duration: LavkooMotion.of(context).duration * .6,
          child: TextButton(
            onPressed: isThere ? onTap : null,
            child: Text(getTranslated('reset', context)!,
                style: textBold.copyWith(
                    fontSize: 14,
                    color: LavkooLook.of(context).garden.sandText)),
          ),
        ),
      );
}

/// What is asked, and at the end of its line what the answer is so far.
class _Question extends StatelessWidget {
  const _Question(this.name, {required this.child, this.answer, this.words});

  /// The key of what it is called.
  final String name;
  final String? answer;

  /// The name of a question the shop itself has written.
  final String? words;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Row(children: [
            Semantics(
              header: true,
              child: Text(words ?? getTranslated(name, context)!,
                  style: tajawalHeavy.copyWith(
                      fontSize: 16, height: 1.3, color: palette.text)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(answer ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: textMedium.copyWith(
                      fontSize: 14, height: 1.3, color: palette.mutedText)),
            ),
          ]),
        ),
        child,
      ]),
    );
  }
}

/// The ways to stand in order, two and two that belong together.
class _Orders extends StatelessWidget {
  const _Orders(this.taken, {required this.onTake});

  final ProductOrder taken;
  final ValueChanged<ProductOrder> onTake;

  static const double _gap = 8;

  @override
  Widget build(BuildContext context) {
    const orders = ProductOrder.values;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(children: [
        for (var pair = 0; pair < orders.length; pair += 2) ...[
          if (pair > 0) const SizedBox(height: _gap),
          IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final order in orders.skip(pair).take(2)) ...[
                if (order != orders[pair]) const SizedBox(width: _gap),
                Expanded(
                  child: _Order(
                    getTranslated(order.words, context)!,
                    isTaken: order == taken,
                    onTap: () => onTake(order),
                  ),
                ),
              ],
            ]),
          ),
        ],
      ]),
    );
  }
}

class _Order extends StatelessWidget {
  const _Order(this.words, {required this.isTaken, required this.onTap});

  final String words;
  final bool isTaken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final garden = look.garden;
    final time = LavkooMotion.of(context).duration * .6;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      child: LavkooPress(
        outline: RoundOutline.all(16),
        isSelected: isTaken,
        onTap: onTap,
        child: AnimatedContainer(
          duration: time,
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isTaken ? garden.lamp.colors.last : garden.fill,
            gradient: isTaken ? garden.lamp : null,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color:
                    isTaken ? garden.sand.withValues(alpha: 0) : garden.line),
          ),
          child: AnimatedDefaultTextStyle(
            duration: time,
            textAlign: TextAlign.center,
            style: textBold.copyWith(
                fontSize: 14,
                height: 1.3,
                color: isTaken ? garden.lampInk : look.palette.text),
            child: Text(words),
          ),
        ),
      ),
    );
  }
}

/// The departments in their niches. The parts of one that was chosen unfold under them.
class _Departments extends StatelessWidget {
  const _Departments(
      {required this.all, required this.draft, required this.onAsk});

  final List<CategoryModel> all;
  final Narrowing draft;
  final ValueChanged<Narrowing> onAsk;

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);
    bool isChosen(CategoryModel category) =>
        draft.categories.any((one) => one.id == category.id);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooArchRow(
        count: all.length,
        width: 78,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        arch: (at, width) => LavkooArch(
          name: all[at].name ?? '',
          picture: all[at].displayImageUrl,
          width: width,
          isChosen: isChosen(all[at]),
          onTap: () => onAsk(draft.turning(all[at])),
        ),
      ),
      LavkooGrows(
        duration: motion.distance > 0 ? motion.duration : Duration.zero,
        curve: motion.curve,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final category in all)
              if (isChosen(category) &&
                  (category.subCategories?.isNotEmpty ?? false))
                _Parts(category, draft: draft, onAsk: onAsk),
          ],
        ),
      ),
    ]);
  }
}

/// The parts of a department: the whole of it, or some.
class _Parts extends StatelessWidget {
  const _Parts(this.category, {required this.draft, required this.onAsk});

  final CategoryModel category;
  final Narrowing draft;
  final ValueChanged<Narrowing> onAsk;

  @override
  Widget build(BuildContext context) {
    final chosen = draft.partsOf(category);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Row(children: [
        LavkooChip(
          '${getTranslated('all', context)} ${keptApart(category.name ?? '')}',
          isOn: chosen.isEmpty,
          onTap: () {
            var whole = draft;
            for (final part in chosen) {
              whole = whole.turningPart(part);
            }
            onAsk(whole);
          },
        ),
        for (final part in category.subCategories!)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: LavkooChip(
              part.name ?? '',
              isOn: chosen.any((one) => one.id == part.id),
              onTap: () => onAsk(draft.turningPart(part)),
            ),
          ),
      ]),
    );
  }
}

/// Names to choose from, and over a long row of them a field that finds one.
class _Among<T> extends StatefulWidget {
  const _Among({
    required this.all,
    required this.nameOf,
    required this.hint,
    required this.builder,
  });

  final List<T> all;
  final String Function(T) nameOf;

  /// The key of what the field says.
  final String hint;
  final Widget Function(List<T> found) builder;

  @override
  State<_Among<T>> createState() => _AmongState<T>();
}

class _AmongState<T> extends State<_Among<T>> {
  static const int _seenAtOnce = 12;

  final _written = TextEditingController();

  @override
  void dispose() {
    _written.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = _written.text.trim().toLowerCase();
    final found = [
      for (final one in widget.all)
        if (widget.nameOf(one).toLowerCase().contains(words)) one
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.all.length > _seenAtOnce)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
          child: LavkooSearchField(
            controller: _written,
            hint: getTranslated(widget.hint, context)!,
            onChanged: (_) => setState(() {}),
            onClear: () => setState(() {}),
            onSearch: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          ),
        ),
      if (found.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(getTranslated('no_name_like_that', context)!,
              style: textRegular.copyWith(
                  fontSize: 14,
                  color: LavkooLook.of(context).palette.mutedText)),
        )
      else
        widget.builder(found),
    ]);
  }
}

/// The marks of the makers on their plates, in one row that is pushed aside.
class _Makers extends StatelessWidget {
  const _Makers(this.all, {required this.chosen, required this.onTurn});

  final List<BrandModel> all;
  final List<BrandModel> chosen;
  final ValueChanged<BrandModel> onTurn;

  static const double _width = 88;
  static const double _plate = 66;
  static const double _line = 20;

  static TextStyle get _nameStyle =>
      textBold.copyWith(fontSize: 13, height: 1.3);

  @override
  Widget build(BuildContext context) => SizedBox(
        height: _plate +
            2 * (_Maker.ring + _Maker.edge) +
            8 +
            MediaQuery.textScalerOf(context).scale(_line),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: all.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (context, at) => _Maker(
            all[at],
            isChosen: chosen.any((one) => one.id == all[at].id),
            onTap: () => onTurn(all[at]),
          ),
        ),
      );
}

class _Maker extends StatelessWidget {
  const _Maker(this.brand, {required this.isChosen, required this.onTap});

  final BrandModel brand;
  final bool isChosen;
  final VoidCallback onTap;

  static const double ring = 3;
  static const double edge = 2;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final name = brand.name ?? '';

    return LavkooPress(
      outline: RoundOutline.all(20),
      isSelected: isChosen,
      onTap: onTap,
      child: SizedBox(
        width: _Makers._width,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedContainer(
            duration: LavkooMotion.of(context).duration * .6,
            padding: const EdgeInsets.all(ring),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: isChosen ? look.garden.sand : look.garden.strongLine,
                  width: edge),
            ),
            child: SizedBox(
              height: _Makers._plate,
              child: LavkooWindow(
                outline: RoundOutline.all(16),
                child: LavkooMarkPlate(
                    name: name, mark: brand.imageFullUrl?.path, air: 4),
              ),
            ),
          ),
          const SizedBox(height: 8),
          LavkooWholeWords(Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            textDirection: directionOf(name),
            strutStyle: exactLines(_Makers._nameStyle),
            style: _Makers._nameStyle.copyWith(
                color: isChosen ? look.garden.sandText : look.garden.secondInk),
          )),
        ]),
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips(this.chips);

  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Wrap(spacing: 8, runSpacing: 8, children: chips),
      );
}

/// The shades as they lie in their pans, or the names of what else a product is marked by.
class _Marks extends StatelessWidget {
  const _Marks(this.all, {required this.chosen, required this.onTurn});

  final List<NarrowingMark> all;
  final List<NarrowingMark> chosen;
  final ValueChanged<NarrowingMark> onTurn;

  static const double _pan = 26;

  @override
  Widget build(BuildContext context) => _Unfolding(
        count: all.length,
        isAlwaysSeen: (at) => chosen.contains(all[at]),
        builder: (at) => LavkooChip(
          all[at].name,
          isOn: chosen.contains(all[at]),
          onTap: () => onTurn(all[at]),
          leading: all[at].isShade
              ? SizedBox.square(
                  dimension: _pan,
                  child: PanInItsWell(
                      colour: ShadePan.colourOf(all[at].value),
                      isChosen: false),
                )
              : null,
        ),
      );
}

/// Names without a picture.
class _Names extends StatelessWidget {
  const _Names(this.all, {required this.chosen, required this.onTurn});

  final List<AuthorModel> all;
  final List<AuthorModel> chosen;
  final ValueChanged<AuthorModel> onTurn;

  bool _isChosen(int at) => chosen.any((other) => other.id == all[at].id);

  @override
  Widget build(BuildContext context) => _Unfolding(
        count: all.length,
        isAlwaysSeen: _isChosen,
        builder: (at) => LavkooChip(all[at].name ?? '',
            isOn: _isChosen(at), onTap: () => onTurn(all[at])),
      );
}

/// A long row of names opens when it is asked to; what was taken is always seen.
class _Unfolding extends StatefulWidget {
  const _Unfolding(
      {required this.count, required this.isAlwaysSeen, required this.builder});

  final int count;
  final bool Function(int at) isAlwaysSeen;
  final Widget Function(int at) builder;

  @override
  State<_Unfolding> createState() => _UnfoldingState();
}

class _UnfoldingState extends State<_Unfolding> {
  static const int _first = 12;

  bool _isOpen = false;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var at = 0; at < widget.count; at++)
              if (_isOpen || at < _first || widget.isAlwaysSeen(at))
                widget.builder(at),
          ]),
          if (widget.count > _first)
            TextButton(
              onPressed: () => setState(() => _isOpen = !_isOpen),
              child: Text(
                  getTranslated(_isOpen ? 'see_less' : 'see_more', context)!,
                  style: textBold.copyWith(
                      fontSize: 14,
                      color: LavkooLook.of(context).garden.sandText)),
            ),
        ]),
      );
}
