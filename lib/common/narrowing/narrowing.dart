import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/features/brand/domain/models/brand_model.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/search_product/domain/models/author_model.dart';

/// How a list of products stands in order: the word the shop's server knows it by, and the key of what it is called.
enum ProductOrder {
  shops('default', 'order_of_the_shop'),
  newest('latest', 'order_newest_first'),
  cheapest('low-high', 'order_cheapest_first'),
  dearest('high-low', 'order_dearest_first'),
  fromA('a-z', 'order_from_a'),
  fromZ('z-a', 'order_from_z');

  const ProductOrder(this.asked, this.words);

  final String asked;
  final String words;
}

enum ProductKind {
  every('all', 'all_product_search'),
  physical('physical', 'physical'),
  digital('digital', 'digital');

  const ProductKind(this.asked, this.words);

  final String asked;
  final String words;
}

/// What a list of products is narrowed by and how it stands in order. The first page and every page after it are asked for with the same one.
@immutable
class Narrowing {
  const Narrowing({
    this.within = const [],
    this.ofBrand,
    this.order = ProductOrder.shops,
    this.kind = ProductKind.every,
    this.least,
    this.most,
    this.categories = const [],
    this.parts = const [],
    this.brands = const [],
    this.authors = const [],
    this.houses = const [],
  });

  /// The department the whole list is of, after every one it stands in: the server knows a part only together with its department.
  final List<int> within;

  /// The brand the whole list is of.
  final int? ofBrand;

  final ProductOrder order;
  final ProductKind kind;

  /// The prices it stays between, in the shop's own money.
  final double? least;
  final double? most;

  final List<CategoryModel> categories;

  /// Of the [categories]: where only some parts of one are wanted, those.
  final List<SubCategory> parts;
  final List<BrandModel> brands;
  final List<AuthorModel> authors;
  final List<AuthorModel> houses;

  bool get hasPrices => least != null || most != null;

  bool get isNone => count == 0;

  /// How many things were chosen, each of which can be taken back by itself.
  int get count =>
      (order == ProductOrder.shops ? 0 : 1) +
      (kind == ProductKind.every ? 0 : 1) +
      (hasPrices ? 1 : 0) +
      parts.length +
      categories.where((one) => partsOf(one).isEmpty).length +
      brands.length +
      authors.length +
      houses.length;

  List<SubCategory> partsOf(CategoryModel category) => [
        for (final part in parts)
          if (category.subCategories?.any((one) => one.id == part.id) ?? false)
            part
      ];

  /// The same, of one department and nothing beside it. [path] leads to it from the entrance of the shop.
  Narrowing inside(List<int> path) => _with(within: path);

  /// The same, of one brand and no other.
  Narrowing ofOneBrand(int brand) => _with(ofBrand: brand);

  Narrowing inOrder(ProductOrder order) => _with(order: order);

  /// A book has an author and a publisher, and a thing has a brand: what the other kind was asked for goes with it.
  Narrowing ofKind(ProductKind kind) => _with(
        kind: kind,
        brands: kind == ProductKind.digital ? const [] : null,
        authors: kind == ProductKind.physical ? const [] : null,
        houses: kind == ProductKind.physical ? const [] : null,
      );

  Narrowing between(double? least, double? most) =>
      _with(prices: (least, most));

  /// Two prices that were written the wrong way round change places.
  Narrowing get settled => switch ((least, most)) {
        (final from?, final to?) when from > to => between(to, from),
        _ => this,
      };

  /// With or without the whole department.
  Narrowing turning(CategoryModel category) => _with(
        categories: _turned(categories, category, (one) => one.id),
        parts: [
          for (final part in parts)
            if (!partsOf(category).contains(part)) part
        ],
      );

  /// With or without a part of a department. The department stays when its last part goes.
  Narrowing turningPart(SubCategory part) =>
      _with(parts: _turned(parts, part, (one) => one.id));

  Narrowing turningBrand(BrandModel brand) =>
      _with(brands: _turned(brands, brand, (one) => one.id));

  Narrowing turningAuthor(AuthorModel author) =>
      _with(authors: _turned(authors, author, (one) => one.id));

  Narrowing turningHouse(AuthorModel house) =>
      _with(houses: _turned(houses, house, (one) => one.id));

  /// The server looks for a product among the parts that are named, whichever department they are of: beside a part of one department, another
  /// that is wanted whole names all of its own.
  String get askedCategories => jsonEncode([
        ...within,
        for (final category in categories) ...[
          category.id,
          for (final part in partsOf(category).isNotEmpty
              ? partsOf(category)
              : parts.isNotEmpty
                  ? category.subCategories ?? const <SubCategory>[]
                  : const <SubCategory>[])
            part.id,
        ],
      ]);

  String get askedBrands => jsonEncode(
      ofBrand == null ? [for (final brand in brands) brand.id] : [ofBrand]);
  String get askedAuthors =>
      jsonEncode([for (final author in authors) author.id]);
  String get askedHouses => jsonEncode([for (final house in houses) house.id]);

  /// The server looks between two prices or at none: a side that was left open is given one nothing lies beyond.
  String get askedLeast => hasPrices ? '${least ?? 0}' : '';
  String get askedMost => hasPrices ? '${most ?? _beyondEveryPrice}' : '';

  static const int _beyondEveryPrice = 1000000000000;

  Narrowing _with({
    List<int>? within,
    int? ofBrand,
    ProductOrder? order,
    ProductKind? kind,
    (double?, double?)? prices,
    List<CategoryModel>? categories,
    List<SubCategory>? parts,
    List<BrandModel>? brands,
    List<AuthorModel>? authors,
    List<AuthorModel>? houses,
  }) =>
      Narrowing(
        within: within ?? this.within,
        ofBrand: ofBrand ?? this.ofBrand,
        order: order ?? this.order,
        kind: kind ?? this.kind,
        least: prices == null ? least : prices.$1,
        most: prices == null ? most : prices.$2,
        categories: categories ?? this.categories,
        parts: parts ?? this.parts,
        brands: brands ?? this.brands,
        authors: authors ?? this.authors,
        houses: houses ?? this.houses,
      );

  static List<T> _turned<T>(List<T> chosen, T one, int? Function(T) idOf) =>
      chosen.any((other) => idOf(other) == idOf(one))
          ? [
              for (final other in chosen)
                if (idOf(other) != idOf(one)) other
            ]
          : [...chosen, one];

  String get _asked => [
        order.asked,
        kind.asked,
        askedLeast,
        askedMost,
        askedCategories,
        askedBrands,
        askedAuthors,
        askedHouses,
      ].join(' ');

  @override
  bool operator ==(Object other) =>
      other is Narrowing && other._asked == _asked;

  @override
  int get hashCode => _asked.hashCode;
}

/// What a list can be narrowed by: what its server answers to, and what the shop has of each. A question without answers is not asked.
@immutable
class NarrowingOffer {
  const NarrowingOffer({
    this.hasOrder = true,
    this.hasPrices = true,
    this.hasKinds = false,
    this.lowest,
    this.highest,
    this.categories = const [],
    this.brands = const [],
    this.authors = const [],
    this.houses = const [],
  });

  final bool hasOrder;
  final bool hasPrices;
  final bool hasKinds;

  /// Between which prices the shop's products lie, in its own money.
  final double? lowest;
  final double? highest;
  final List<CategoryModel> categories;
  final List<BrandModel> brands;
  final List<AuthorModel> authors;
  final List<AuthorModel> houses;

  /// The same for a list that is of one department already, or of one brand.
  NarrowingOffer within({bool department = false, bool brand = false}) =>
      NarrowingOffer(
        hasOrder: hasOrder,
        hasPrices: hasPrices,
        hasKinds: hasKinds,
        lowest: lowest,
        highest: highest,
        categories: department ? const [] : categories,
        brands: brand ? const [] : brands,
        authors: authors,
        houses: houses,
      );
}
