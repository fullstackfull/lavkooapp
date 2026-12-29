import 'dart:math';

import 'package:flutter/foundation.dart' show mergeSort;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/brand_shelves.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/category_shelves.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/shop_shelves.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/taxonomy_entry.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// Category, brand and vendor rails — the three lists whose entries are all "a picture, a name,
/// and somewhere to go".
///
/// One renderer, and every display style the builder offers for each:
///
///   category_grid   circles · cards · tiles · chips · rail · mosaic · rows
///   brand_slider    marquee · grid · story
///   vendor_slider   cards · rail · compact
///
/// The styles share the same entry model and tap handling; only the arrangement changes, which is
/// what lets a merchant flip a category row from round shortcuts to image tiles and see the same
/// change on the phone without a release.
class TaxonomySectionRenderer extends SectionRenderer {
  const TaxonomySectionRenderer();

  @override
  List<String> get types => const ['category_grid', 'brand_slider', 'vendor_slider'];

  @override
  bool canRender(ThemeSectionSchema section) => section.source.isApi;

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) =>
      _TaxonomySection(section: section, kind: _Kind.of(section.type));
}

/// What distinguishes one taxonomy rail from another.
/// Every look this renderer can draw.
enum TaxonomyLayout {
  circleRail,
  cardRail,
  shopCards,
  vendorStorefront,
  labelledGrid,
  bareGrid,
  nameCards,
  chips,
  compactList,
  tileRail,
  mosaic,
  rows,
  logoStrip,
  logoGrid,
}

/// The layout a taxonomy section's display style asks for.
///
/// Written per section type because the three types offer three different vocabularies for the
/// same shelf: a category grid speaks of circles and chips, a brand slider of marquee and story, a
/// vendor rail of cards and compact. Reading them through one switch is how the brand slider's
/// three styles all ended up drawing the same rail — none of its words appeared in it.
TaxonomyLayout taxonomyLayoutFor(String type, String? variant) {
  return switch (type) {
    'brand_slider' => switch (variant) {
      'grid' => TaxonomyLayout.logoGrid,
      'story' => TaxonomyLayout.circleRail,
      // The marks alone, running past, as on the website.
      _ => TaxonomyLayout.logoStrip,
    },
    'vendor_slider' => switch (variant) {
      'rail' => TaxonomyLayout.cardRail,
      'compact' => TaxonomyLayout.compactList,
      'logos' => TaxonomyLayout.circleRail,
    // The storefront card: cover, logo, badges, stats and a way in.
      'storefront' => TaxonomyLayout.vendorStorefront,
      _ => TaxonomyLayout.shopCards,
    },
  // category_grid, and anything new that lands here before it has a branch of its own.
    _ => switch (variant) {
      'cards' => TaxonomyLayout.nameCards,
      'tiles' => TaxonomyLayout.bareGrid,
      'chips' => TaxonomyLayout.chips,
      'rail' => TaxonomyLayout.tileRail,
      'mosaic' => TaxonomyLayout.mosaic,
      'rows' => TaxonomyLayout.rows,
      _ => TaxonomyLayout.circleRail,
    },
  };
}

enum _Kind {
  category(actionType: 'category'),
  brand(actionType: 'brand'),
  vendor(actionType: 'vendor');

  const _Kind({required this.actionType});

  /// The action type a tap produces — the same vocabulary the server uses for links.
  final String actionType;

  static _Kind of(String sectionType) => switch (sectionType) {
    'brand_slider' => _Kind.brand,
    'vendor_slider' => _Kind.vendor,
    _ => _Kind.category,
  };
}

class _TaxonomySection extends StatefulWidget {
  const _TaxonomySection({required this.section, required this.kind});

  final ThemeSectionSchema section;
  final _Kind kind;

  @override
  State<_TaxonomySection> createState() => _TaxonomySectionState();
}

class _TaxonomySectionState extends State<_TaxonomySection> {
  static const ThemeActionResolver _actions = ThemeActionResolver();
  static const int _everyShop = 200;
  static const int _last = 1 << 30;

  /// Requests this section's data if the controller does not hold it.
  ///
  /// Called from build, not initState, on purpose: Flutter reuses this State when a republish
  /// swaps the section in place (same widget type, same position), so initState never runs again —
  /// and a republish also clears fetched data, which would have left the section on its shimmer
  /// forever. loadSectionData is idempotent, so asking on every build is safe; the post-frame
  /// deferral keeps the notify out of the build.
  void _ensureDataRequested() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final section = widget.section;
      // The shops picked by hand may stand anywhere in the list, which comes in pages.
      final source = section.settings.ids('shop_ids').isEmpty
          ? section.source
          : section.source.askingFor(_everyShop);
      context
          .read<DynamicThemeController>()
          .loadSectionData(section, source: source);
    });
  }

  void _open(TaxonomyEntry entry) => _actions.go(
    context,
    ThemeAction(type: widget.kind.actionType, id: entry.id, slug: entry.slug),
  );

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final limit = widget.kind == _Kind.vendor &&
            section.settings.ids('shop_ids').isNotEmpty
        ? section.settings.ids('shop_ids').length
        : section.settings.integer('limit', 12).clamp(1, 40);

    return Consumer<DynamicThemeController>(
      builder: (context, controller, _) {
        final response = controller.dataFor(section);
        if (response == null) _ensureDataRequested();
        if (response == null || controller.isSectionLoading(section)) {
          return ThemeSectionShell(
            section: section,
            trailing: ThemeViewAll.forSection(section),
            child: _Bones(_layoutOf(context, section)),
          );
        }

        final entries = _picked(TaxonomyEntry.listFrom(response.response?.data))
            .take(limit)
            .toList();
        if (entries.isEmpty) return const SizedBox.shrink();

        // The vendor sections' stats toggle (default on, like the web): rating and how much
        // the shop sells, under its name. Brand and category entries never carry the fields.
        final showStats = widget.kind == _Kind.vendor &&
            section.settings.flag('stats', true);

        final Widget body = switch (_layoutOf(context, section)) {
          TaxonomyLayout.tileRail =>
            ArchRail(entries: entries, onOpen: _open),
          TaxonomyLayout.labelledGrid || TaxonomyLayout.bareGrid =>
            ArchGrid(section: section, entries: entries, onOpen: _open),
          TaxonomyLayout.circleRail => MedalRail(
              entries: entries,
              onOpen: _open,
              // The marks of brands and shops are shown whole and never cut round.
              areMarks: widget.kind != _Kind.category),
          TaxonomyLayout.chips =>
            CategoryPills(entries: entries, onOpen: _open),
          TaxonomyLayout.mosaic =>
            CategoryMosaic(entries: entries, onOpen: _open),
          TaxonomyLayout.rows =>
            CategoryRows(section: section, entries: entries, onOpen: _open),
          TaxonomyLayout.nameCards => CategoryNameCards(
              section: section, entries: entries, onOpen: _open),
          TaxonomyLayout.logoStrip =>
            BrandStrip(entries: entries, onOpen: _open),
          TaxonomyLayout.logoGrid =>
            BrandGrid(section: section, entries: entries, onOpen: _open),
          TaxonomyLayout.shopCards => ShopStreet(
              entries: entries,
              onOpen: _open,
              width: _frontOf(context),
              showStats: showStats),
          TaxonomyLayout.cardRail => ShopStalls(
              entries: entries, onOpen: _open, showStats: showStats),
          TaxonomyLayout.vendorStorefront => ShopStreet(
              entries: entries,
              onOpen: _open,
              width: _largeFront,
              showStats: showStats,
              isLarge: true),
          TaxonomyLayout.compactList =>
            ShopList(entries: entries, onOpen: _open, showStats: showStats),
        };

        return ThemeSectionShell(
          section: section,
          trailing: ThemeViewAll.forSection(section),
          hasParts: true,
          child: body,
        );
      },
    );
  }

  static const double _largeFront = 268;

  /// As many fronts beside each other as were asked for on a phone, with the edge of the next in sight, as far as a name on them can
  /// still be read.
  double _frontOf(BuildContext context) =>
      switch (widget.section.settings.forScreen(context, 'columns')) {
        final columns? => max(
            ShopStreet.narrowest,
            MediaQuery.sizeOf(context).width / (columns.clamp(1, 4) + .3) -
                _airOfAFront),
        _ => 196,
      };
  static const double _airOfAFront = 12;

  /// The rows the merchant picked, in the order they were picked, or all of them.
  Iterable<TaxonomyEntry> _picked(List<TaxonomyEntry> entries) {
    final ids = widget.section.settings.ids(switch (widget.kind) {
      _Kind.category => 'category_ids',
      _Kind.vendor => 'shop_ids',
      _Kind.brand => '',
    });
    if (ids.isEmpty) {
      final shown = entries.where((entry) => !entry.isInner).toList();
      // The website puts the categories in the order their shop numbered them, whichever way the
      // answer lists them.
      if (widget.kind == _Kind.category) {
        mergeSort(shown,
            compare: (one, other) =>
                (one.place ?? _last).compareTo(other.place ?? _last));
      }
      return shown;
    }

    return ids
        .map((id) =>
            entries.where((entry) => (entry.shopId ?? entry.id) == id).firstOrNull)
        .nonNulls;
  }

  /// The look says how the tiles of the categories are shaped, and the section which of the other
  /// styles it takes, as on the website.
  TaxonomyLayout _layoutOf(BuildContext context, ThemeSectionSchema section) {
    final layout = taxonomyLayoutFor(section.type, section.variant);
    final look = LavkooLook.of(context);
    final isTheLooks = widget.kind == _Kind.category &&
        layout == TaxonomyLayout.bareGrid;
    if (!isTheLooks) return layout;

    return switch (look.components.category) {
      LookCategory.tiles => TaxonomyLayout.labelledGrid,
      LookCategory.circles => TaxonomyLayout.circleRail,
      LookCategory.pills => TaxonomyLayout.chips,
    };
  }
}

/// What is on its way, in the shape the entries of [layout] will have.
class _Bones extends StatelessWidget {
  const _Bones(this.layout);

  final TaxonomyLayout layout;

  static const int _count = 5;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final arch = ArchRail.widthOf(context);
    final card = RoundOutline(look.cardCorners);
    final (double width, double height, PaneOutline outline, bool isNamed) =
        switch (layout) {
      TaxonomyLayout.circleRail => (
          MedalRail.size,
          MedalRail.size,
          RoundOutline.all(MedalRail.size / 2),
          true,
        ),
      TaxonomyLayout.chips => (118, 46, RoundOutline.all(23), false),
      TaxonomyLayout.logoStrip => (76, 76, RoundOutline.all(24), false),
      TaxonomyLayout.logoGrid || TaxonomyLayout.nameCards => (
          164,
          118,
          card,
          false,
        ),
      TaxonomyLayout.shopCards => (
          196,
          ShopStreet.heightOf(false),
          RoundOutline.all(20),
          false,
        ),
      TaxonomyLayout.cardRail => (
          ShopStalls.width,
          ShopStalls.height,
          card,
          true,
        ),
      TaxonomyLayout.compactList => (
          MediaQuery.sizeOf(context).width - SectionEdge.of(context) * 2,
          164,
          card,
          false,
        ),
      TaxonomyLayout.vendorStorefront => (
          _TaxonomySectionState._largeFront,
          ShopStreet.heightOf(true),
          RoundOutline.all(20),
          false,
        ),
      TaxonomyLayout.rows || TaxonomyLayout.mosaic => (
          MediaQuery.sizeOf(context).width - SectionEdge.of(context) * 2,
          172,
          card,
          false,
        ),
      _ => (arch, arch * 1.24, NicheOutline(foot: arch * .19), true),
    };

    return LavkooBones(
      child: ShelfRail(
        count: _count,
        width: width,
        height: height + (isNamed ? 24 : 0),
        item: (_) => Column(mainAxisSize: MainAxisSize.min, children: [
          LavkooBone(width: width, height: height, outline: outline),
          if (isNamed) ...[
            const SizedBox(height: 10),
            LavkooBone(width: width * .62, height: 11),
          ],
        ]),
      ),
    );
  }
}
