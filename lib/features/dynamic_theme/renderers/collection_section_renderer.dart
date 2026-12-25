import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_product_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/brand_directory.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/taxonomy_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_columns.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_products.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/shade_under_words.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// The sections that lay a part of the catalogue out to be chosen from: a story and the products it
/// tells of, every brand under its letter, and a few products with their facts side by side.
class CollectionSectionRenderer extends SectionRenderer {
  const CollectionSectionRenderer();

  @override
  List<String> get types =>
      const ['editorial_collection', 'brand_directory', 'compare_products'];

  @override
  bool canRender(ThemeSectionSchema section) => section.source.isApi;

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) =>
      switch (section.type) {
        'brand_directory' =>
          _BrandDirectory(key: ValueKey(section.uuid), section: section),
        'compare_products' => _Comparison(section: section),
        _ => _EditorialCollection(section: section),
      };
}

/// The side a line begins on, for one that is read the other way round than its page.
TextAlign _sideOf(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
        ? TextAlign.right
        : TextAlign.left;

bool _isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= 600;

/// A large picture with its story, and the products that belong to it.
class _EditorialCollection extends StatelessWidget {
  const _EditorialCollection({required this.section});

  final ThemeSectionSchema section;

  static const Color _ivory = Color(0xFFFFFDF7);

  /// How far the products come up over the picture in the arrangement that lays them on it.
  static const double _overlap = 120;

  bool get _hasPicture => section.settings.string('image') != null;

  @override
  Widget build(BuildContext context) => SectionProducts(
        section: section,
        builder: (context, products) {
          // A story without the products it promises is not told, as on the website.
          if (products != null && products.isEmpty) {
            return const SizedBox.shrink();
          }

          return ThemeSectionShell(
            section: section,
            hasHeading: false,
            hasParts: true,
            child: Builder(
                builder: (context) =>
                    _drawn(context, _shown(context, products))),
          );
        },
      );

  /// On a phone, and beside the picture, the products stand in rows of two, where a last one alone
  /// would leave a hole.
  List<Product> _shown(BuildContext context, List<Product>? products) {
    final all = [
      ...?products?.take(section.settings.integer('limit', 4).clamp(1, 12))
    ];
    final isInTwos = section.variant == 'side' || _across(context) == 2;
    return isInTwos && all.length > 2 && all.length.isOdd
        ? all.sublist(0, all.length - 1)
        : all;
  }

  int _across(BuildContext context) =>
      section.settings.forScreen(context, 'columns')?.clamp(1, 6) ??
      (_isWide(context)
          ? section.settings.integer('columns', 4).clamp(1, 6)
          : 2);

  Widget _drawn(BuildContext context, List<Product> products) {
    final settings = section.settings;
    final look = ThemeStyle.of(context).look;
    final edge = SectionEdge.of(context);
    final gap = look.layout.gridGap;
    final room = MediaQuery.sizeOf(context).width - edge * 2;
    final corners =
        BorderRadius.circular(edge == 0 ? 0 : look.glass.radius * 1.15);
    final columns = _across(context);

    if (section.variant == 'side' && _isWide(context)) {
      const across = 2;
      final beside = (room - 24) * 6 / 11;
      final sides = [
        Expanded(
          flex: 5,
          child: SectionPart(
              child: _cover(context, corners,
                  height: math.max(
                      480, _heightOf(context, products, across, beside, gap)))),
        ),
        const SizedBox(width: 24),
        Expanded(flex: 6, child: _grid(context, products, across, beside, gap)),
      ];
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: edge),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: settings.string('media_side') == 'end'
              ? sides.reversed.toList(growable: false)
              : sides,
        ),
      );
    }

    if (section.variant == 'over' && _hasPicture && products.isNotEmpty) {
      final inside = room - 20;
      final below = _heightOf(context, products, columns, inside, gap);

      return Padding(
        padding: EdgeInsets.symmetric(horizontal: edge),
        child: Stack(children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            bottom: math.max(0, below - _overlap),
            child: SectionPart(
              child: ClipRRect(
                  borderRadius: corners,
                  child: ThemePicture(settings: settings)),
            ),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                  minHeight: (_isWide(context) ? 560 : 440) - _overlap),
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: SectionPart(
                  child: ClipRRect(
                    borderRadius: corners.copyWith(
                        bottomLeft: Radius.zero, bottomRight: Radius.zero),
                    child: ShadeUnderWords(
                        isAtTheTop: true, child: _words(context, isOver: true)),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: _grid(context, products, columns, inside, gap),
            ),
          ]),
        ]),
      );
    }

    final across = section.variant == 'side' ? 2 : columns;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: edge),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionPart(
            child:
                _cover(context, corners, height: _isWide(context) ? 460 : 400)),
        if (products.isNotEmpty) ...[
          const SizedBox(height: 16),
          _grid(context, products, across, room, gap),
        ],
      ]),
    );
  }

  /// The picture with the words at its foot, or the words alone where there is no picture.
  Widget _cover(BuildContext context, BorderRadius corners,
          {required double height}) =>
      !_hasPicture
          ? _words(context, isOver: false)
          : ClipRRect(
              borderRadius: corners,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: height),
                child: Stack(
                  alignment: AlignmentDirectional.bottomStart,
                  children: [
                    Positioned.fill(
                        child: ThemePicture(settings: section.settings)),
                    ShadeUnderWords(child: _words(context, isOver: true)),
                  ],
                ),
              ),
            );

  Widget _words(BuildContext context, {required bool isOver}) {
    final style = ThemeStyle.of(context);
    final type = style.look.typography;
    final ink = isOver ? _ivory : style.textPrimary;
    final quiet = isOver ? _ivory : style.mutedText;
    final button = ThemeButton.of(context, section.settings,
        usual: 'view_all', action: section.viewAll, isOnPicture: isOver);

    Widget line(String text, double size, Color color, FontWeight weight,
            double height) =>
        Text(text,
            textDirection: directionOf(text),
            style: TextStyle(
                color: color,
                fontSize: size,
                height: height,
                fontWeight: weight));

    return Padding(
      padding: EdgeInsets.all(isOver ? 22 : 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (section.eyebrow case final eyebrow?)
            line(eyebrow, 14, quiet.withValues(alpha: isOver ? .85 : 1),
                FontWeight.w500, 1.35),
          if (section.title case final title?)
            line(title, 24, ink, type.headingWeight, 1.3),
          if (section.subtitle case final subtitle?)
            Padding(
                padding: const EdgeInsets.only(top: 6),
                child: line(
                    subtitle, 14, quiet, FontWeight.w400, type.lineHeight)),
          if (button != null)
            Padding(padding: const EdgeInsets.only(top: 16), child: button),
        ],
      ),
    );
  }

  double _cardHeight(
          BuildContext context, int columns, double room, double gap) =>
      LavkooProductCard.heightOf(context, ThemeStyle.of(context).look,
          SectionColumns.widthOf(room, columns, gap),
          hasAction: section.settings.flag('add_to_cart', true));

  double _heightOf(BuildContext context, List<Product> products, int columns,
      double room, double gap) {
    final rows = (products.length / columns).ceil();
    return rows == 0
        ? 0
        : rows * _cardHeight(context, columns, room, gap) + (rows - 1) * gap;
  }

  Widget _grid(BuildContext context, List<Product> products, int columns,
          double room, double gap) =>
      SectionColumns(columns: columns, gap: gap, children: [
        for (final product in products)
          SizedBox(
            height: _cardHeight(context, columns, room, gap),
            child: ProductWidget(
                productModel: product,
                margin: 0,
                showCartButton: section.settings.flag('add_to_cart', true)),
          ),
      ]);
}

/// Every brand under its first letter, with the letters to jump by and a field to find one.
class _BrandDirectory extends StatefulWidget {
  const _BrandDirectory({super.key, required this.section});

  final ThemeSectionSchema section;

  @override
  State<_BrandDirectory> createState() => _BrandDirectoryState();
}

class _BrandDirectoryState extends State<_BrandDirectory> {
  final Map<String, GlobalKey> _places = {};
  String _wanted = '';

  int get _limit =>
      widget.section.settings.integer('limit', 200).clamp(10, 400);

  @override
  Widget build(BuildContext context) => SectionAnswer(
        section: widget.section,
        source: widget.section.source.askingFor(_limit),
        builder: (context, isAnswered, data) {
          final brands = ListedBrand.from(data).take(_limit).toList();
          if (isAnswered && brands.isEmpty) return const SizedBox.shrink();

          return ThemeSectionShell(
            section: widget.section,
            child: Builder(
              builder: (context) =>
                  isAnswered ? _directory(context, brands) : _waiting(context),
            ),
          );
        },
      );

  Widget _waiting(BuildContext context) {
    final style = ThemeStyle.of(context);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: SectionColumns(columns: 2, gap: 12, children: [
        for (var place = 0; place < 6; place++)
          Container(
              height: 44,
              decoration: BoxDecoration(
                  color: style.surface, borderRadius: style.look.innerCorners)),
      ]),
    );
  }

  Widget _directory(BuildContext context, List<ListedBrand> brands) {
    final settings = widget.section.settings;
    final edge = SectionEdge.of(context);
    final all = brandsByLetter(brands);
    final found =
        _wanted.isEmpty ? all : brandsByLetter(brandsNamed(_wanted, brands));
    final isLogos = widget.section.variant == 'logos';
    final columns = _columnsFor(context, brands, edge, isLogos: isLogos);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (settings.flag('with_search', true))
        Padding(
          padding: EdgeInsets.fromLTRB(edge, 0, edge, 14),
          child: _field(context),
        ),
      if (settings.flag('letters', true) && all.length > 1)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _letters(context, all.keys, found, edge),
        ),
      for (final MapEntry(key: letter, value: named) in found.entries)
        _LetterOfBrands(
          key: _places.putIfAbsent(letter, GlobalKey.new),
          letter: letter,
          brands: named,
          columns: columns,
          edge: edge,
          isLogos: isLogos,
        ),
      if (found.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(horizontal: edge, vertical: 18),
          child: Semantics(
            liveRegion: true,
            child: Text(getTranslated('no_brand_has_this_name', context) ?? '',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: ThemeStyle.of(context).mutedText, fontSize: 15)),
          ),
        ),
    ]);
  }

  int _columnsFor(BuildContext context, List<ListedBrand> brands, double edge,
      {required bool isLogos}) {
    final asked =
        widget.section.settings.forScreen(context, 'columns')?.clamp(1, 6) ??
            (_isWide(context)
                ? widget.section.settings.integer('columns', 4).clamp(1, 6)
                : 2);
    final fitting = columnsThatHoldWholeWords(
      context,
      names: brands.map((brand) => brand.name),
      style: _LetterOfBrands.nameStyle(Colors.black),
      columns: asked,
      tileWidth: (columns) =>
          SectionColumns.widthOf(MediaQuery.sizeOf(context).width - edge * 2,
              columns, _LetterOfBrands.gap) -
          (isLogos ? 24 : 0),
    );

    // Large letters are given the whole row before a word of them is cut.
    return fitting == 2 && MediaQuery.textScalerOf(context).scale(1) > 1.6
        ? 1
        : fitting;
  }

  Widget _field(BuildContext context) {
    final style = ThemeStyle.of(context);
    OutlineInputBorder line(Color color, [double width = 1]) =>
        OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: BorderSide(color: color, width: width));

    return Semantics(
      label: getTranslated('a_field_to_find_a_brand', context),
      child: TextField(
        onChanged: (words) => setState(() => _wanted = words.trim()),
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        textInputAction: TextInputAction.search,
        autocorrect: false,
        style: TextStyle(color: style.textPrimary, fontSize: 15),
        decoration: InputDecoration(
          hintText: getTranslated('search_brands', context),
          hintStyle: TextStyle(color: style.mutedText, fontSize: 15),
          prefixIcon: Icon(Icons.search_rounded, color: style.mutedText),
          filled: true,
          fillColor: style.surface,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          enabledBorder: line(style.border),
          focusedBorder: line(style.primary, 2),
        ),
      ),
    );
  }

  Widget _letters(BuildContext context, Iterable<String> letters,
      Map<String, List<ListedBrand>> found, double edge) {
    final style = ThemeStyle.of(context);

    return Semantics(
      label: getTranslated('letters_to_jump_by', context),
      container: true,
      explicitChildNodes: true,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: edge),
        child: Row(children: [
          for (final letter in letters)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: Semantics(
                button: true,
                enabled: found.containsKey(letter),
                child: Material(
                  color: style.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: style.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap:
                        found.containsKey(letter) ? () => _goTo(letter) : null,
                    child: Container(
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(letter,
                          style: TextStyle(
                              color: found.containsKey(letter)
                                  ? style.textPrimary
                                  : style.mutedText,
                              fontSize: 16,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  void _goTo(String letter) {
    final place = _places[letter]?.currentContext;
    if (place == null) return;
    final motion = LavkooMotion.of(context);
    Scrollable.ensureVisible(place,
        duration: motion.isReduced ? Duration.zero : motion.duration * 1.4,
        curve: motion.curve);
  }
}

/// The brands of one letter.
class _LetterOfBrands extends StatefulWidget {
  const _LetterOfBrands({
    super.key,
    required this.letter,
    required this.brands,
    required this.columns,
    required this.edge,
    required this.isLogos,
  });

  final String letter;
  final List<ListedBrand> brands;
  final int columns;
  final double edge;
  final bool isLogos;

  static const double gap = 12;

  static TextStyle nameStyle(Color color) => TextStyle(
      color: color, fontSize: 15, height: 1.35, fontWeight: FontWeight.w500);

  @override
  State<_LetterOfBrands> createState() => _LetterOfBrandsState();
}

class _LetterOfBrandsState extends State<_LetterOfBrands> {
  static const ThemeActionResolver _actions = ThemeActionResolver();

  ScrollPosition? _page;

  /// Whether the letter came near the screen. A shop may have hundreds of brands, and the logos of
  /// those nobody scrolls to are not asked for.
  bool _isNear = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isNear || !widget.isLogos) return;
    _page?.removeListener(_look);
    _page = Scrollable.maybeOf(context, axis: Axis.vertical)?.position
      ?..addListener(_look);
    WidgetsBinding.instance.addPostFrameCallback((_) => _look());
  }

  void _look() {
    if (!mounted || _isNear) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final screen = MediaQuery.sizeOf(context).height;
    final top = box.localToGlobal(Offset.zero).dy;
    if (top > screen * 1.5 || top + box.size.height < -screen / 2) return;

    _page?.removeListener(_look);
    setState(() => _isNear = true);
  }

  @override
  void dispose() {
    _page?.removeListener(_look);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: widget.edge),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Divider(height: 1, color: style.border),
        Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Semantics(
            header: true,
            child: Text(widget.letter,
                style: TextStyle(
                    color: style.primary,
                    fontSize: 28,
                    height: 1.2,
                    fontWeight: style.look.typography.headingWeight)),
          ),
        ),
        SectionColumns(
          columns: widget.columns,
          gap: widget.isLogos ? _LetterOfBrands.gap : 0,
          isLevel: widget.isLogos && widget.columns > 1,
          children: [
            for (final brand in widget.brands)
              widget.isLogos ? _logo(context, brand) : _name(context, brand),
          ],
        ),
        const SizedBox(height: 14),
      ]),
    );
  }

  void _open(ListedBrand brand) => _actions.go(
      context,
      ThemeAction(
          type: 'brand', id: brand.id, slug: brand.slug, label: brand.name));

  Widget _name(BuildContext context, ListedBrand brand) => InkWell(
        onTap: () => _open(brand),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(brand.name,
              textDirection: directionOf(brand.name),
              textAlign: _sideOf(context),
              style: _LetterOfBrands.nameStyle(
                  ThemeStyle.of(context).textPrimary)),
        ),
      );

  /// A logo stands on the light it was drawn for, by night as well.
  Widget _logo(BuildContext context, ListedBrand brand) {
    final style = ThemeStyle.of(context);

    return Material(
      color: const Color(0xFFFFFDF7),
      shape: RoundedRectangleBorder(
        borderRadius: style.look.cardCorners,
        side: BorderSide(color: style.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(brand),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            // A brand without a logo is its name, in the middle of the card.
            if (brand.image != null) ...[
              SizedBox(
                height: 60,
                child: !_isNear
                    ? null
                    : ExcludeSemantics(
                        child: CustomImageWidget(
                            image: brand.image!,
                            width: double.infinity,
                            fit: BoxFit.contain)),
              ),
              const SizedBox(height: 8),
            ],
            Text(brand.name,
                textAlign: TextAlign.center,
                textDirection: directionOf(brand.name),
                style: _LetterOfBrands.nameStyle(const Color(0xFF0B2E22))),
          ]),
        ),
      ),
    );
  }
}

/// A few products with what the shop knows of each, side by side.
class _Comparison extends StatelessWidget {
  const _Comparison({required this.section});

  final ThemeSectionSchema section;

  static const int _most = 4;

  @override
  Widget build(BuildContext context) => SectionProducts(
        section: section,
        builder: (context, products) {
          final compared = [...?products?.take(_most)];
          if (compared.isEmpty) return const SizedBox.shrink();

          return ThemeSectionShell(
            section: section,
            child: Builder(builder: (context) => _table(context, compared)),
          );
        },
      );

  /// What is known, each with its name. A fact the shop's answer holds of none of them is left out;
  /// one it holds of some is a dash at the others.
  List<(String, List<String>)> _facts(
      BuildContext context, List<Product> products) {
    final settings = section.settings;
    String told(String key) => getTranslated(key, context) ?? '';

    String? rating(Product product) {
      final given = product.reviews;
      if (given == null) return null;
      if (given.isEmpty) return told('no_ratings_yet');
      final sum = given.fold(0, (sum, review) => sum + (review.rating ?? 0));
      return '${(sum / given.length).toStringAsFixed(1)} / 5 (${given.length})';
    }

    String? stock(Product product) => product.productType == null
        ? null
        : told(product.productType == 'physical' &&
                (product.currentStock ?? 0) <= 0
            ? 'out_of_stock'
            : 'in_stock');

    final facts = <(String, String? Function(Product))>[
      ('price', (product) => ProductWidget.sellingPrice(context, product)),
      if (settings.flag('show_brand', true))
        ('brand_of_the_product', (product) => product.brand?.name),
      if (settings.flag('show_category', true))
        ('category', (product) => product.categoryName),
      if (settings.flag('show_rating', true)) ('rating', rating),
      if (settings.flag('show_stock', true)) ('availability', stock),
    ];

    return [
      for (final (name, of) in facts)
        if (products.map(of).toList() case final known
            when known.any((fact) => fact?.trim().isNotEmpty ?? false))
          (told(name), [for (final fact in known) fact ?? '—']),
    ];
  }

  Widget _table(BuildContext context, List<Product> products) {
    final style = ThemeStyle.of(context);
    final look = style.look;
    final edge = SectionEdge.of(context);
    final room = MediaQuery.sizeOf(context).width - edge * 2 - 2;
    // Two are seen whole; of a third its edge, so that the table is swiped.
    final width = _isWide(context) || products.length <= 2
        ? room / products.length
        : room * .44;
    final hasCart = section.settings.flag('add_to_cart', true);
    final facts = _facts(context, products);

    TableRow row(List<Widget> cells, {bool isFirst = false}) => TableRow(
          decoration: isFirst
              ? null
              : BoxDecoration(
                  border: Border(top: BorderSide(color: style.border))),
          children: [
            for (final cell in cells)
              Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  child: cell),
          ],
        );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: edge),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: style.surface,
          borderRadius: edge == 0 ? BorderRadius.zero : look.cardCorners,
          border: Border.all(color: style.border),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width * products.length,
            child: Table(children: [
              row(isFirst: true, [
                for (final product in products)
                  SizedBox(
                    height: LavkooProductCard.heightOf(
                        context, look, width - 16,
                        hasAction: hasCart),
                    child: ProductWidget(
                      productModel: product,
                      margin: 0,
                      showCartButton: hasCart,
                      // Both are told below, where they can be compared.
                      showBrand: false,
                      showRating: false,
                    ),
                  ),
              ]),
              for (final (name, known) in facts)
                row([
                  for (final (at, fact) in known.indexed)
                    // Each cell says what it is of, so that a table that is swiped, or heard, is
                    // understood without its first column.
                    Semantics(
                      label: '${products[at].name}, $name: $fact',
                      excludeSemantics: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              style: TextStyle(
                                  color: style.mutedText, fontSize: 12)),
                          const SizedBox(height: 2),
                          Text(fact,
                              textDirection: directionOf(fact),
                              textAlign: _sideOf(context),
                              style: TextStyle(
                                  color: style.textPrimary,
                                  fontSize: 14.5,
                                  height: 1.35,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                ]),
            ]),
          ),
        ),
      ),
    );
  }
}
