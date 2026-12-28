import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_product_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_tabs.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/product_section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_products.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_grows.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// Several shelves under one heading, named beside each other. The products of each are asked for
/// when it is opened for the first time.
class ProductTabs extends StatefulWidget {
  const ProductTabs({super.key, required this.section});

  final ThemeSectionSchema section;

  @override
  State<ProductTabs> createState() => _ProductTabsState();
}

class _ProductTabsState extends State<ProductTabs> {
  int _open = 0;

  String _nameOf(int shelf) {
    final blocks = widget.section.blocks;
    final settings = shelf < blocks.length ? blocks[shelf].settings : null;
    return settings?.string('label') ??
        settings?.string('title') ??
        '${shelf + 1}';
  }

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final shelves = section.source.tabs;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooTabs(
        labels: [
          for (var shelf = 0; shelf < shelves.length; shelf++) _nameOf(shelf)
        ],
        index: _open,
        onSelect: (shelf) => setState(() => _open = shelf),
        edge: SectionEdge.of(context),
      ),
      const SizedBox(height: 16),
      Consumer<DynamicThemeController>(
        builder: (context, controller, _) =>
            _shelf(context, _productsOf(controller, shelves[_open])),
      ),
    ]);
  }

  /// What stands on the open shelf, or null while it is on its way.
  List<Product>? _productsOf(
      DynamicThemeController controller, SectionSource source) {
    if (!source.isApi) return const [];
    final key = '${widget.section.uuid}#$_open';
    final held = controller.keyedData(key);
    if (held == null || !held.isSuccess) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.loadKeyedData(key, source);
      });
    }
    return held == null || controller.isKeyLoading(key)
        ? null
        : productsFrom(held.response?.data)
            .take(widget.section.settings.integer('limit', 8).clamp(1, 40))
            .toList();
  }

  Widget _shelf(BuildContext context, List<Product>? products) {
    final time = LavkooMotion.of(context).duration * .6;

    return LavkooGrows(
      duration: time,
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      clipBehavior: Clip.none,
      child: AnimatedSwitcher(
        duration: time,
        layoutBuilder: (shown, gone) => Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [...gone, if (shown != null) shown],
        ),
        child: KeyedSubtree(
          key: ValueKey((_open, products == null)),
          child: LavkooLevelCards(
            hasShades: products?.any(ProductWidget.offersShades) ?? false,
            child: _arranged(context, products),
          ),
        ),
      ),
    );
  }

  Widget _arranged(BuildContext context, List<Product>? products) {
    final section = widget.section;
    final showCart = section.settings.flag('add_to_cart', true);
    if (products != null && products.isEmpty) {
      return LavkooEmpty(
          scene: LavkooScene.shelf,
          size: 104,
          title: getTranslated('no_product_found', context) ?? '');
    }
    if (section.variant == 'grid' ||
        section.settings.string('style') == 'grid') {
      return ProductGrid(settings: section.settings, products: products);
    }
    return products == null
        ? ProductRailShimmer(hasAction: showCart)
        : ProductRail(products: products, showCart: showCart);
  }
}
