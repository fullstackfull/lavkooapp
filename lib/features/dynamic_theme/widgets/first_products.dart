import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_counter.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/product_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_products.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';

/// The first products of the page's own first row of them, on a counter at the foot of the part
/// that leads the page.
///
/// They are asked for once and stand in their own section further down as well.
class FirstProducts extends StatelessWidget {
  const FirstProducts(
      {super.key,
      required this.section,
      required this.overlap,
      required this.lead});

  /// Whose products they are.
  final ThemeSectionSchema section;
  final double overlap;
  final Widget Function(double foot) lead;

  /// Of the parts that [follow] the one that leads, the first with products, or null where it is
  /// the very next and its products are near enough.
  static ThemeSectionSchema? of(List<ThemeSectionSchema> follow) {
    final place = follow.indexWhere(ProductSectionRenderer.sells);
    return place > 0 ? follow[place] : null;
  }

  @override
  Widget build(BuildContext context) => SectionProducts(
        section: section,
        builder: (context, products) => LavkooCounter(
          products: products,
          place: 'first-of-${section.uuid}',
          edge: SectionEdge.of(context),
          overlap: overlap,
          lead: lead,
        ),
      );
}
