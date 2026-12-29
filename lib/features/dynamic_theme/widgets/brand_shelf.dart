import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_shelf.dart';
import 'package:syriapharmacy/features/brand/widgets/brand_sign.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/shown_product.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';

/// The name of the brand a section is about, on the plate that hangs over its page as well, and the way to all it makes.
class BrandPlate extends StatelessWidget {
  const BrandPlate({super.key, required this.section});

  /// The plate of [section], or null where the server names no brand for it.
  static Widget? of(ThemeSectionSchema section) =>
      section.type == 'brand_showcase' && nameIn(section) != null
          ? BrandPlate(section: section)
          : null;

  static String? nameIn(ThemeSectionSchema section) =>
      section.settings.part('brand').string('name');

  final ThemeSectionSchema section;

  @override
  Widget build(BuildContext context) {
    final way = ThemeViewAll.wayOf(context, section);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: BrandSign(
        name: nameIn(section)!,
        mark: section.settings.part('brand').string('image'),
        hasMark: section.settings.flag('logo', true),
        isNailed: true,
        way: way?.words,
        onTap: way?.go,
      ),
    );
  }
}

/// What a brand makes, standing on its board.
class BrandShelf extends StatelessWidget {
  const BrandShelf(
      {super.key,
      required this.products,
      required this.place,
      required this.columns,
      this.hasButton = true});

  final List<Product> products;
  final String place;

  /// Null is one long board that slides.
  final int? columns;
  final bool hasButton;

  /// What is seen of the board above the line things stand on.
  static const double _behind = LavkooBoard.height - LavkooBoard.top;

  @override
  Widget build(BuildContext context) => ShownProducts(
        count: products.length,
        columns: columns,
        width: 158,
        along: const LavkooBoard(),
        alongAt: (width) => ShownProduct.heightFor(context, width) - _behind,
        item: (context, at, width) => ShownProduct(
          products[at],
          key: ValueKey(products[at].id),
          place: place,
          photoHeight: ShownProduct.heightFor(context, width),
          hasButton: hasButton,
          hasSaving: true,
          stand: (context, photo) => Padding(
              padding: const EdgeInsets.only(bottom: LavkooBoard.top - 4),
              child: photo),
        ),
      );
}
