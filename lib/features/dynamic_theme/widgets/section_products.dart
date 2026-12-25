import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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

/// The products a section names, asked for once it is built.
class SectionProducts extends StatefulWidget {
  const SectionProducts(
      {super.key, required this.section, required this.builder});

  final ThemeSectionSchema section;

  /// Given null until the shop has answered, and an empty list where it has none of them.
  final Widget Function(BuildContext context, List<Product>? products) builder;

  @override
  State<SectionProducts> createState() => _SectionProductsState();
}

class _SectionProductsState extends State<SectionProducts> {
  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    if (!section.source.isApi) return widget.builder(context, const []);

    return Consumer<DynamicThemeController>(
      builder: (context, controller, _) {
        final response = controller.dataFor(section);
        if (response == null || !response.isSuccess) {
          // After the frame: asking tells whoever listens, which a build may not do.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) controller.loadSectionData(section);
          });
        }
        return widget.builder(context,
            response == null ? null : productsFrom(response.response?.data));
      },
    );
  }
}
