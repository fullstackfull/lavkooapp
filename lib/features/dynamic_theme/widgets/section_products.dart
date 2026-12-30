import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_product_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';

/// Products out of whatever shape the endpoint returned.
///
/// The catalogue endpoints are consistent today — `{total_size, products: [...]}` — but a section
/// follows a URL the server chose, and one endpoint returning a bare list must cost that section
/// and nothing more. Every branch that cannot produce products produces none.
List<Product> productsFrom(dynamic data) {
  try {
    final raw = switch (data) {
      {'products': final List<dynamic> items} => items,
      List<dynamic> items => items,
      {'data': final List<dynamic> items} => items,
      // Deal-of-the-day answers with ONE formatted product, not a wrapper —
      // a bare object with an id is that product.
      Map<String, dynamic> single when single.containsKey('id') => [single],
      _ => const <dynamic>[],
    };

    return raw
        .whereType<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList(growable: false);
  } catch (_) {
    return const [];
  }
}

/// Asks for what a section shows. Every section calls this with every build and not only while it has nothing: the controller holds what
/// came, and asks the shop again only for what is older than prices may be.
///
/// After the frame: asking tells whoever listens, which a build may not do.
void askForTheSection(BuildContext context,
        void Function(DynamicThemeController controller) ask) =>
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) ask(context.read<DynamicThemeController>());
    });

/// The products a section names, asked for once it is built.
class SectionProducts extends StatelessWidget {
  const SectionProducts(
      {super.key, required this.section, required this.builder});

  final ThemeSectionSchema section;

  /// Given null until the shop has answered, and an empty list where it has none of them.
  final Widget Function(BuildContext context, List<Product>? products) builder;

  @override
  Widget build(BuildContext context) => !section.source.isApi
      ? builder(context, const [])
      : SectionAnswer(
          section: section,
          builder: (context, isAnswered, data) {
            final products = isAnswered ? productsFrom(data) : null;
            return LavkooLevelCards(
              hasShades: products?.any(ProductWidget.offersShades) ?? false,
              child: Builder(builder: (context) => builder(context, products)),
            );
          },
        );
}

/// What the shop answered to the address a section names, asked for once it is built.
class SectionAnswer extends StatefulWidget {
  const SectionAnswer(
      {super.key, required this.section, this.source, required this.builder});

  final ThemeSectionSchema section;

  /// What is asked in place of the section's own address, for more of the same.
  final SectionSource? source;

  /// Given no data where the shop could not answer.
  final Widget Function(BuildContext context, bool isAnswered, dynamic data)
      builder;

  @override
  State<SectionAnswer> createState() => _SectionAnswerState();
}

class _SectionAnswerState extends State<SectionAnswer> {
  @override
  Widget build(BuildContext context) => Consumer<DynamicThemeController>(
        builder: (context, controller, _) {
          final section = widget.section;
          final response = controller.dataFor(section);
          askForTheSection(
              context,
              (controller) =>
                  controller.loadSectionData(section, source: widget.source));
          return widget.builder(
              context, response != null, response?.response?.data);
        },
      );
}
