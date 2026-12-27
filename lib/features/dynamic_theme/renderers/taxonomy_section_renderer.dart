import 'dart:math' as math;

import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:flutter/foundation.dart' show mergeSort;
import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/running_strip.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_columns.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:syriapharmacy/utill/dimensions.dart';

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

  void _open(_Entry entry) => _actions.go(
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
            child: const _Shimmer(),
          );
        }

        final entries =
            _picked(_entriesFrom(response.response?.data)).take(limit).toList();
        if (entries.isEmpty) return const SizedBox.shrink();

        // The vendor sections' stats toggle (default on, like the web): rating and how much
        // the shop sells, under its name. Brand and category entries never carry the fields.
        final showStats = widget.kind == _Kind.vendor &&
            section.settings.flag('stats', true);

        final Widget body = switch (_layoutOf(context, section)) {
          TaxonomyLayout.shopCards => _CardRail(
              entries: entries,
              onTap: _open,
              // As many beside each other as were asked for on a phone, with the edge of the next
              // in sight; else the width a shop's card has always had.
              width: switch (section.settings.forScreen(context, 'columns')) {
                final columns? => MediaQuery.sizeOf(context).width /
                    (columns.clamp(1, 4) + .3),
                _ => 200,
              },
              height: 120,
              showStats: showStats),
          TaxonomyLayout.vendorStorefront => _VendorStorefrontRail(
              entries: entries, onTap: _open, showStats: showStats),
          TaxonomyLayout.compactList =>
              _CompactList(entries: entries, onTap: _open, showStats: showStats),
          TaxonomyLayout.labelledGrid => _ImageGrid(
              section: section, entries: entries, onTap: _open, labelBelow: true),
          TaxonomyLayout.bareGrid => _ImageGrid(
              section: section, entries: entries, onTap: _open, labelBelow: false),
          TaxonomyLayout.chips => _Chips(entries: entries, onTap: _open),
          TaxonomyLayout.tileRail => _TileRail(entries: entries, onTap: _open),
          TaxonomyLayout.mosaic => _Mosaic(entries: entries, onTap: _open),
          TaxonomyLayout.rows => _TintedRows(
              section: section, entries: entries, onTap: _open),
          TaxonomyLayout.nameCards => _NameCards(
              section: section, entries: entries, onTap: _open),
          TaxonomyLayout.circleRail => _CircleRail(
              entries: entries,
              onTap: _open,
              // شعار الماركة يظهر كامل داخل الدائرة بدون قص
              containImages: widget.kind == _Kind.brand,
              size: widget.kind == _Kind.brand ? 70 : 68),
          TaxonomyLayout.logoGrid =>
            _LogoGrid(section: section, entries: entries, onTap: _open),
          TaxonomyLayout.logoStrip =>
            _LogoStrip(entries: entries, onTap: _open),
          TaxonomyLayout.cardRail => _CardRail(
              entries: entries,
              onTap: _open,
              width: 132,
              height: 70,
              showStats: showStats),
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

  /// The rows the merchant picked, in the order they were picked, or all of them.
  Iterable<_Entry> _picked(List<_Entry> entries) {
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

  /// Entries out of whatever the endpoint returned.
  ///
  /// The three endpoints do not agree on a wrapper — categories and brands answer with a bare
  /// list, sellers with an object — and none of them may be allowed to throw here. Everything
  /// that is not a usable row is dropped rather than raised.
  List<_Entry> _entriesFrom(dynamic data) {
    try {
      final raw = switch (data) {
        List<dynamic> items => items,
        {'data': final List<dynamic> items} => items,
        {'sellers': final List<dynamic> items} => items,
        {'categories': final List<dynamic> items} => items,
        {'brands': final List<dynamic> items} => items,
        _ => const <dynamic>[],
      };

      return raw
          .whereType<Map>()
          .expand(_withInner)
          .where((entry) => entry.name != null)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }
}

/// [json] and the categories inside it, which a merchant may have picked as well.
Iterable<_Entry> _withInner(Map<dynamic, dynamic> json, [bool isInner = false]) sync* {
  yield _Entry.fromJson(json, isInner: isInner);
  if (json['childes'] case final List<dynamic> inner) {
    for (final child in inner.whereType<Map>()) {
      yield* _withInner(child, true);
    }
  }
}

/// The storefront card: a vendor as a store rather than a logo.
///
/// Everything on it is data the shop already publishes — the merchant's own
/// banner, their logo, how many products they carry, what shoppers rated them,
/// whether they are open. Nothing is inferred: the «متجر رسمي» badge is the
/// platform's own `author_type`, and a rating appears only when reviews exist.
/// Each absent field simply removes its own line, so a bare store still reads
/// as a balanced card.
class _VendorStorefrontRail extends StatelessWidget {
  const _VendorStorefrontRail(
      {required this.entries, required this.onTap, this.showStats = true});

  final List<_Entry> entries;
  final void Function(_Entry) onTap;
  final bool showStats;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 214,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        itemCount: entries.length,
        separatorBuilder: (_, __) =>
        const SizedBox(width: Dimensions.paddingSizeSmall),
        itemBuilder: (context, index) => SectionPart(
          index: index,
          child: _VendorStorefrontCard(
              entry: entries[index],
              showStats: showStats,
              onTap: () => onTap(entries[index])),
        ),
      ),
    );
  }
}

class _VendorStorefrontCard extends StatelessWidget {
  const _VendorStorefrontCard(
      {required this.entry, required this.onTap, required this.showStats});

  final _Entry entry;
  final VoidCallback onTap;
  final bool showStats;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final bool hasRating =
        (entry.reviewCount ?? 0) > 0 && (entry.rating ?? 0) > 0;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        width: 232,
        decoration: BoxDecoration(
          color: style.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: style.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Cover, with the logo riding its lower edge.
          SizedBox(
            height: 84,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(14)),
                  child: entry.cover != null
                      ? CustomImageWidget(image: entry.cover!, fit: BoxFit.cover)
                      : DecoratedBox(
                      decoration:
                      BoxDecoration(gradient: style.look.glow(style.primary))),
                ),
              ),
              if (entry.closed)
                PositionedDirectional(
                  top: 8,
                  end: 8,
                  child: Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      // Dark under white letters, whatever colours the section stands in.
                      color: const Color(0xB814221B),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      getTranslated('temporarily_closed', context) ?? '',
                      style:
                      textBold.copyWith(fontSize: 9, color: Colors.white),
                    ),
                  ),
                ),
              PositionedDirectional(
                start: 12,
                bottom: -18,
                child: Container(
                  width: 46,
                  height: 46,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: style.border),
                  ),
                  child: entry.image != null
                      ? CustomImageWidget(
                      image: entry.image!, fit: BoxFit.contain)
                      : Icon(Icons.storefront_outlined,
                      size: 22, color: style.primary),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(
                      child: Text(
                        entry.name ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: robotoBold.copyWith(
                            fontSize: Dimensions.fontSizeDefault,
                            color: style.textPrimary),
                      ),
                    ),
                    if (entry.official) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.verified_rounded,
                          size: 14, color: style.look.palette.success),
                    ],
                  ]),
                  if (entry.official)
                    Text(
                      getTranslated('official_store', context) ?? '',
                      maxLines: 1,
                      style: textRegular.copyWith(
                          fontSize: 9, color: style.look.palette.success),
                    ),
                  if (showStats) ...[
                    const SizedBox(height: 3),
                    Row(children: [
                      if (hasRating) ...[
                        const Icon(Icons.star_rate_rounded,
                            color: BrandColors.star, size: 13),
                        Text(
                          '${entry.rating!.toStringAsFixed(1)} (${entry.reviewCount})',
                          style: textRegular.copyWith(
                              fontSize: 10, color: style.mutedText),
                        ),
                        if ((entry.productCount ?? 0) > 0)
                          Text(' · ',
                              style: textRegular.copyWith(
                                  fontSize: 10, color: style.mutedText)),
                      ],
                      if ((entry.productCount ?? 0) > 0)
                        Flexible(
                          child: Text(
                            countedWords(
                                context, entry.productCount!, 'items'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textRegular.copyWith(
                                fontSize: 10, color: style.mutedText),
                          ),
                        ),
                    ]),
                  ],
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      gradient: style.look.glow(style.primary),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      getTranslated('visit_store', context) ?? '',
                      maxLines: 1,
                      style: robotoBold.copyWith(
                          fontSize: 10.5, color: style.look.palette.onPrimary),
                    ),
                  ),
                ]),
          ),
        ]),
      ),
    );
  }
}

/// One row of a taxonomy endpoint, reduced to what a tile needs.
class _Entry {
  const _Entry(
      {this.id,
        this.slug,
        this.name,
        this.image,
        this.rating,
        this.productCount,
        this.cover,
        this.reviewCount,
        this.official = false,
        this.closed = false,
        this.shopId,
        this.place,
        this.isInner = false});

  final int? id;

  /// The shop's own number, where the row is of its seller.
  final int? shopId;

  /// The number its shop gave it among the categories, the lowest first.
  final int? place;

  /// Whether it stands inside another category, and is shown only where it was picked.
  final bool isInner;
  final String? slug;
  final String? name;
  final String? image;

  /// What a buyer weighs before entering a store — carried only by the sellers endpoint.
  final double? rating;
  final int? productCount;

  /// The shop's own storefront banner, if the merchant uploaded one. Never the
  /// logo stretched wide: with no cover the card draws a brand field instead.
  final String? cover;

  /// How many shoppers actually rated the store. A rating with no reviews behind
  /// it is not shown at all.
  final int? reviewCount;

  /// The platform's own store — an explicit `author_type`, not an inference.
  final bool official;

  /// Closed for a holiday or by the merchant: worth saying before a tap.
  final bool closed;

  factory _Entry.fromJson(Map<dynamic, dynamic> json, {bool isInner = false}) {
    // Shops carry their display name under `name` on the shop object, brands and categories
    // directly. Reading both keeps one parser serving all three.
    final shop = json['shop'];
    final source = shop is Map ? shop : json;

    return _Entry(
      id: int.tryParse('${json['id'] ?? source['id'] ?? ''}'),
      shopId: shop is Map ? int.tryParse('${shop['id'] ?? ''}') : null,
      place: int.tryParse('${json['priority'] ?? ''}'),
      isInner: isInner,
      rating: double.tryParse('${json['average_rating'] ?? ''}'),
      productCount: int.tryParse('${json['product_count'] ?? ''}'),
      reviewCount: int.tryParse('${json['review_count'] ?? ''}'),
      official: '${source['author_type'] ?? ''}' == 'admin',
      closed: '${json['temporary_close'] ?? source['temporary_close'] ?? ''}' == '1' ||
          '${json['temporary_close'] ?? source['temporary_close'] ?? ''}' == 'true' ||
          '${json['is_vacation_mode_now'] ?? ''}' == 'true' ||
          '${source['vacation_status'] ?? ''}' == 'true',
      cover: _text(
        source['banner_full_url']?['path'] ??
            source['offer_banner_full_url']?['path'] ??
            source['bottom_banner_full_url']?['path'],
      ),
      slug: _text(json['slug'] ?? source['slug']),
      name: _text(source['name'] ?? json['name']),
      // The merchant's phone image first, wherever this row came from — a shop, a brand or a
      // category. The server falls back to the web image inside each `mobile_*` key, so reading
      // them first is not a risk: an entry with no mobile image still arrives with a picture.
      image: _text(
        source['mobile_image_full_url']?['path'] ??
            json['mobile_image_full_url']?['path'] ??
            source['mobile_icon_full_url']?['path'] ??
            json['mobile_icon_full_url']?['path'] ??
            source['image_full_url']?['path'] ??
            json['image_full_url']?['path'] ??
            source['icon_full_url']?['path'] ??
            json['icon_full_url']?['path'] ??
            source['image'] ??
            json['image'],
      ),
    );
  }

  static String? _text(dynamic value) {
    if (value == null) return null;
    final text = '$value'.trim();
    return text.isEmpty || text == 'null' ? null : text;
  }
}

/// Round shortcuts in a scrolling row — the category rail.
class _CircleRail extends StatelessWidget {
  const _CircleRail({
    required this.entries,
    required this.onTap,
    this.size = 68,
    this.containImages = false,
  });

  final List<_Entry> entries;
  final void Function(_Entry entry) onTap;

  /// قطر الدائرة.
  final double size;

  /// true = الصورة تظهر كاملة على خلفية بيضاء (للشعارات)، false = تملأ الدائرة.
  final bool containImages;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);

    return SizedBox(
      height: rowHeight(context, fixed: size + 8, letters: 36),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        itemCount: entries.length,
        separatorBuilder: (_, __) =>
        const SizedBox(width: Dimensions.paddingSizeSmall),
        itemBuilder: (context, index) {
          final entry = entries[index];

          return SectionPart(index: index, child: InkWell(
            onTap: () => onTap(entry),
            borderRadius: BorderRadius.circular(size),
            child: SizedBox(
              width: size + 14,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // A soft tinted ring lifts the circle off any background and gives every
                  // category the same finished edge — logo images on white no longer bleed
                  // into the page.
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: style.primary.withValues(alpha: .07),
                      border: Border.all(
                        color: style.primary.withValues(alpha: .18),
                        width: 1,
                      ),
                    ),
                    child: ClipOval(
                      child: SizedBox(
                        height: size - 6,
                        width: size - 6,
                        child: entry.image == null
                            ? ColoredBox(color: style.surface)
                            : containImages
                            ? ColoredBox(
                          color: Colors.white,
                          child: Padding(
                            padding: EdgeInsets.all(size * 0.16),
                            child: CustomImageWidget(
                                image: entry.image!,
                                fit: BoxFit.contain),
                          ),
                        )
                            : CustomImageWidget(
                            image: entry.image!, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  _EntryLabel(name: entry.name!),
                ],
              ),
            ),
          ));
        },
      ),
    );
  }
}

/// The marks of the brands running past one after another, as on the website: a mark is read on its
/// own ground, and its name is told to whoever cannot see it.
class _LogoStrip extends StatelessWidget {
  const _LogoStrip({required this.entries, required this.onTap});

  final List<_Entry> entries;
  final void Function(_Entry entry) onTap;

  static const double _size = 54;
  static const double _between = 48;

  /// How many fill the widest page twice over.
  static const int _least = 16;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final corners = BorderRadius.circular(4);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: ShaderMask(
      // Both ends of it fade into the page.
      blendMode: BlendMode.dstIn,
      shaderCallback: (room) => const LinearGradient(
        stops: [0, .08, .92, 1],
        colors: [
          Colors.transparent,
          Colors.black,
          Colors.black,
          Colors.transparent
        ],
      ).createShader(room),
      child: RunningStrip(
        time: const Duration(seconds: 32),
        times: math.max(1, (_least / entries.length).ceil()),
        children: [
          for (final entry in entries)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _between / 2),
              child: Semantics(
                button: true,
                label: entry.name,
                excludeSemantics: true,
                onTap: () => onTap(entry),
                child: InkWell(
                  onTap: () => onTap(entry),
                  borderRadius: corners,
                  child: Container(
                    width: _size,
                    height: _size,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFDF7),
                      borderRadius: corners,
                      border: Border.all(color: palette.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: entry.image == null
                        ? Center(
                            child: Text(
                              entry.name!.characters.first,
                              textScaler: TextScaler.noScaling,
                              style: const TextStyle(
                                  color: Color(0xFF053522),
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800),
                            ),
                          )
                        : CustomImageWidget(
                            image: entry.image!, fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
        ],
      ),
      ),
    );
  }
}

/// The marks of the brands on cards of their own, each with its name under it.
class _LogoGrid extends StatelessWidget {
  const _LogoGrid(
      {required this.section, required this.entries, required this.onTap});

  final ThemeSectionSchema section;
  final List<_Entry> entries;
  final void Function(_Entry entry) onTap;

  static const double _gap = 10;

  /// The narrowest a card is before there is one fewer beside it.
  static const double _least = 150;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final edge = SectionEdge.of(context);
    final room = MediaQuery.sizeOf(context).width - edge * 2;
    final columns =
        section.settings.forScreen(context, 'columns')?.clamp(1, 6) ??
            math.max(2, (room + _gap) ~/ (_least + _gap));

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: edge),
      child: SectionColumns(columns: columns, gap: _gap, isLevel: true, children: [
        for (final entry in entries)
          Material(
            color: style.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
              side: BorderSide(color: style.border),
            ),
            child: InkWell(
              onTap: () => onTap(entry),
              child: Container(
                constraints: const BoxConstraints(minHeight: 110),
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (entry.image != null) ...[
                      SizedBox(
                        width: 110,
                        height: 34,
                        child: ExcludeSemantics(
                          child: CustomImageWidget(
                              image: entry.image!, fit: BoxFit.contain),
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(entry.name!,
                        textAlign: TextAlign.center,
                        textDirection: directionOf(entry.name!),
                        style: _EntryLabel.styleOf(context)?.copyWith(
                            color: style.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Rectangular image cards in a scrolling row — brand logos, shop covers.
class _CardRail extends StatelessWidget {
  const _CardRail({
    required this.entries,
    required this.onTap,
    required this.width,
    required this.height,
    this.showStats = false,
  });

  final List<_Entry> entries;
  final void Function(_Entry entry) onTap;
  final double width;
  final double height;
  final bool showStats;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);

    return SizedBox(
      height: height + (showStats ? 64 : 44),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        itemCount: entries.length,
        separatorBuilder: (_, __) =>
        const SizedBox(width: Dimensions.paddingSizeSmall),
        itemBuilder: (context, index) {
          final entry = entries[index];

          return SectionPart(index: index, child: InkWell(
            borderRadius: BorderRadius.circular(style.radius),
            onTap: () => onTap(entry),
            child: SizedBox(
              width: width,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(style.radius),
                    child: SizedBox(
                      height: height,
                      child: entry.image == null
                          ? ColoredBox(color: style.surface)
                          : CustomImageWidget(
                          image: entry.image!, fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _EntryLabel(name: entry.name!, maxLines: showStats ? 1 : 2),
                  if (showStats) _StatsLine(entry: entry, centred: true),
                ],
              ),
            ),
          ));
        },
      ),
    );
  }
}

/// A fixed grid of images — "cards" carries the label below, "tiles" overlays it on the image.
/// The number of [columns] a grid was given, or as many fewer, down to two, as it takes for no word of its names to be cut in the middle
/// on a narrow phone or under large text.
int columnsThatHoldWholeWords(
  BuildContext context, {
  required Iterable<String> names,
  required TextStyle? style,
  required int columns,
  required double Function(int columns) tileWidth,
}) {
  double widest = 0;
  for (final name in names) {
    final words = TextPainter(
      text: TextSpan(
          text: name, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    widest = math.max(widest, words.minIntrinsicWidth);
    words.dispose();
  }
  int fitting = columns;
  while (fitting > 2 && tileWidth(fitting) < widest) {
    fitting--;
  }

  return fitting;
}

class _ImageGrid extends StatelessWidget {
  const _ImageGrid({
    required this.section,
    required this.entries,
    required this.onTap,
    required this.labelBelow,
  });

  final ThemeSectionSchema section;
  final List<_Entry> entries;
  final void Function(_Entry entry) onTap;
  final bool labelBelow;

  /// Room for a name of two lines, so the pictures of a row are one size whatever their names.
  double _wordsHeight(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(12) * 1.35 * 2;

  double _tileWidth(BuildContext context, int columns) =>
      (MediaQuery.sizeOf(context).width -
          SectionEdge.of(context) * 2 -
          Dimensions.paddingSizeSmall * (columns - 1)) /
      columns;

  double _tileHeight(BuildContext context, int columns) =>
      _tileWidth(context, columns) + 6 + _wordsHeight(context);

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final corners = style.look.innerCorners;
    final asked =
        section.settings.forScreen(context, 'columns')?.clamp(1, 8) ??
            section.settings.integer('columns', 3).clamp(2, 4);
    final columns = labelBelow
        ? columnsThatHoldWholeWords(
            context,
            names: entries.map((entry) => entry.name!),
            style: _EntryLabel.styleOf(context),
            columns: asked,
            tileWidth: (columns) => _tileWidth(context, columns),
          )
        : asked;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: entries.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: Dimensions.paddingSizeSmall,
          crossAxisSpacing: Dimensions.paddingSizeSmall,
          childAspectRatio: labelBelow ? 0.78 : 1,
          mainAxisExtent: labelBelow
              ? _tileHeight(context, columns)
              : null,
        ),
        itemBuilder: (context, index) {
          final entry = entries[index];

          final image = ClipRRect(
            borderRadius: corners,
            child: entry.image != null
                ? CustomImageWidget(
              image: entry.image!,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            )
                : ColoredBox(color: style.surface),
          );

          return SectionPart(index: index, child: InkWell(
            borderRadius: corners,
            onTap: () => onTap(entry),
            child: labelBelow
                ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: image),
                const SizedBox(height: 6),
                SizedBox(
                      height: _wordsHeight(context),
                      child: _EntryLabel(name: entry.name!)),
              ],
            )
                : Stack(
              fit: StackFit.expand,
              children: [
                image,
                // The scrim keeps a white label readable on whatever photo the
                // merchant chose.
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: corners,
                    gradient: const LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.center,
                      colors: [Color(0x8C000000), Color(0x00000000)],
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 10,
                  end: 8,
                  bottom: 9,
                  child: Row(children: [
                    Expanded(
                      child: Text(
                        entry.name!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Icon(forwardChevron(context),
                        size: 16, color: Colors.white),
                  ]),
                ),
              ],
            ),
          ));
        },
      ),
    );
  }
}

/// Text pills that wrap — the densest arrangement, all names visible at once.
/// Cards that give the name the room, with a small picture before it and the way in after it.
class _NameCards extends StatelessWidget {
  const _NameCards(
      {required this.section, required this.entries, required this.onTap});

  final ThemeSectionSchema section;
  final List<_Entry> entries;
  final void Function(_Entry entry) onTap;

  static const double _art = 40;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final edge = SectionEdge.of(context);
    const gap = Dimensions.paddingSizeSmall;
    double roomOf(int columns) =>
        SectionColumns.widthOf(
            MediaQuery.sizeOf(context).width - edge * 2, columns, gap) -
        _art -
        46;
    final asked =
        section.settings.forScreen(context, 'columns')?.clamp(1, 4) ??
            (MediaQuery.sizeOf(context).width < 600 ? 2 : 3);
    final fitting = columnsThatHoldWholeWords(
      context,
      names: entries.map((entry) => entry.name!),
      style: _EntryLabel.styleOf(context),
      columns: asked,
      tileWidth: roomOf,
    );
    // Large letters are given the whole row before a word of them is cut.
    final columns =
        fitting == 2 && MediaQuery.textScalerOf(context).scale(1) > 1.4
            ? 1
            : fitting;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: edge),
      child: SectionColumns(
        columns: columns,
        gap: gap,
        isLevel: columns > 1,
        children: [
          for (final entry in entries)
            Material(
              color: style.surface,
              shape: RoundedRectangleBorder(
                borderRadius: style.look.cardCorners,
                side: BorderSide(color: style.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onTap(entry),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox.square(
                        dimension: _art,
                        child: entry.image == null
                            ? ColoredBox(
                                color: style.look.palette.surfaceAlt,
                                child: Center(
                                  child: ExcludeSemantics(
                                    child: Text(
                                        entry.name!.characters.first,
                                        textScaler: TextScaler.noScaling,
                                        style: TextStyle(
                                            color: style.primary,
                                            fontWeight: FontWeight.w800)),
                                  ),
                                ),
                              )
                            : CustomImageWidget(
                                image: entry.image!, fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(entry.name!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: _EntryLabel.styleOf(context)
                              ?.copyWith(color: style.textPrimary)),
                    ),
                    Icon(forwardChevron(context),
                        size: 18, color: style.mutedText),
                  ]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Categories as calm rows, the name of each on one side and its picture on the other.
class _TintedRows extends StatelessWidget {
  const _TintedRows(
      {required this.section, required this.entries, required this.onTap});

  final ThemeSectionSchema section;
  final List<_Entry> entries;
  final void Function(_Entry entry) onTap;

  /// The colours a row stands on, as the stylesheet of the website mixes them.
  List<Color> _tones(ExperiencePalette palette) {
    Color tint(Color color, double part) =>
        Color.alphaBlend(color.withValues(alpha: part), palette.surface);

    return section.settings.string('row_colors') == 'palette_in_turn'
        ? [
            tint(palette.accent, .26),
            tint(palette.primary, .11),
            tint(palette.highlight, .3),
            palette.surfaceAlt,
          ]
        : [palette.surfaceAlt];
  }

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);
    final tones = _tones(style.look.palette);
    final isPhone = MediaQuery.sizeOf(context).width < 768;
    final columns = isPhone
        ? 1
        : section.settings.integer('row_columns', 2).clamp(1, 3);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: SectionColumns(
        columns: columns,
        gap: isPhone ? 10 : 16,
        isLevel: true,
        children: [
          for (final (index, entry) in entries.indexed)
            Material(
              color: tones[index % tones.length],
              borderRadius: style.look.cardCorners,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onTap(entry),
                child: Row(children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 16),
                      child: Text(entry.name!,
                          style: TextStyle(
                              color: style.textPrimary,
                              fontSize: 18,
                              height: 1.4,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                  SizedBox.square(
                    dimension: 112,
                    child: entry.image == null
                        ? Center(
                            child: ExcludeSemantics(
                              child: Text(entry.name!.characters.first,
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                      color:
                                          style.primary.withValues(alpha: .5),
                                      fontSize: 40,
                                      fontWeight: FontWeight.w700)),
                            ),
                          )
                        : CustomImageWidget(
                            image: entry.image!, fit: BoxFit.cover),
                  ),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}

/// A category as a card: its picture, and its name on the card's own ground under it.
class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.entry, required this.onTap});

  final _Entry entry;
  final VoidCallback onTap;

  /// Room for a name of two lines, so that the pictures of a row are one size.
  static double namesHeight(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(13) * 1.3 * 2 + 16;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);

    return Material(
      color: style.surface,
      shape: RoundedRectangleBorder(
        borderRadius: style.look.cardCorners,
        side: BorderSide(color: style.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: entry.image == null
                      ? ColoredBox(
                          color: style.look.palette.surfaceAlt,
                          child: Center(
                            child: Text(entry.name!.characters.first,
                                textScaler: TextScaler.noScaling,
                                style: TextStyle(
                                    color: style.primary,
                                    fontSize: 30,
                                    fontWeight: FontWeight.w800)),
                          ),
                        )
                      : CustomImageWidget(
                          image: entry.image!,
                          width: double.infinity,
                          fit: BoxFit.cover),
                ),
              ),
              Container(
                height: namesHeight(context),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(entry.name!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: style.textPrimary,
                        fontSize: 13,
                        height: 1.3,
                        fontWeight: FontWeight.w700)),
              ),
            ]),
      ),
    );
  }
}

/// The cards of the categories in one row that is swiped.
class _TileRail extends StatelessWidget {
  const _TileRail({required this.entries, required this.onTap});

  final List<_Entry> entries;
  final void Function(_Entry entry) onTap;

  @override
  Widget build(BuildContext context) {
    // Two and the edge of a third on a phone, so that the row is seen to go on.
    final width = (MediaQuery.sizeOf(context).width * .385).clamp(120.0, 190.0);

    return SizedBox(
      height: width + _CategoryTile.namesHeight(context),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        itemCount: entries.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, index) => SectionPart(
          index: index,
          child: SizedBox(
            width: width,
            child: _CategoryTile(
                entry: entries[index], onTap: () => onTap(entries[index])),
          ),
        ),
      ),
    );
  }
}

/// The cards of the categories in sizes that take turns, six by six: a large one, two small ones, a
/// wide one, and two small ones again. Whatever is left alone in its row has all of it.
class _Mosaic extends StatelessWidget {
  const _Mosaic({required this.entries, required this.onTap});

  final List<_Entry> entries;
  final void Function(_Entry entry) onTap;

  static const double _gap = Dimensions.paddingSizeSmall;
  static const int _inATurn = 6;

  @override
  Widget build(BuildContext context) {
    final low = 118 + _CategoryTile.namesHeight(context);
    final isWide = MediaQuery.sizeOf(context).width >= 600;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: Column(children: [
        for (var first = 0; first < entries.length; first += _inATurn) ...[
          if (first > 0) const SizedBox(height: _gap),
          ...isWide ? _wide(first, low) : _narrow(first, low),
        ],
      ]),
    );
  }

  /// Those from [first] that there are, [most] at most.
  List<int> _from(int first, int most) => [
        for (var at = first; at < math.min(first + most, entries.length); at++)
          at
      ];

  Widget _tile(int at) => SectionPart(
        index: at,
        child: _CategoryTile(
            entry: entries[at], onTap: () => onTap(entries[at])),
      );

  Widget _row(List<int> places, double height) => SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (count, at) in places.indexed) ...[
              if (count > 0) const SizedBox(width: _gap),
              Expanded(child: _tile(at)),
            ],
          ],
        ),
      );

  Iterable<Widget> _spaced(List<Widget> rows) sync* {
    for (final (at, row) in rows.indexed) {
      if (at > 0) yield const SizedBox(height: _gap);
      yield row;
    }
  }

  Iterable<Widget> _narrow(int first, double low) {
    final pairs = [
      (_from(first, 1), low * 2 + _gap),
      (_from(first + 1, 2), low),
      (_from(first + 3, 1), low),
      (_from(first + 4, 2), low),
    ];
    return _spaced([
      for (final (places, height) in pairs)
        if (places.isNotEmpty) _row(places, height),
    ]);
  }

  /// Where there is room, the small ones stand beside the large one.
  Iterable<Widget> _wide(int first, double low) {
    final small = _from(first + 1, 2);
    final broad = _from(first + 3, 1);
    final last = _from(first + 4, 2);

    return _spaced([
      SizedBox(
        height: low * 2 + _gap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _tile(first)),
            if (small.isNotEmpty) ...[
              const SizedBox(width: _gap),
              Expanded(
                child: Column(children: [
                  Expanded(
                      child: _row(small, double.infinity)),
                  if (broad.isNotEmpty) ...[
                    const SizedBox(height: _gap),
                    Expanded(child: _row(broad, double.infinity)),
                  ],
                ]),
              ),
            ],
          ],
        ),
      ),
      if (last.isNotEmpty) _row(last, low),
    ]);
  }
}

class _Chips extends StatelessWidget {
  const _Chips({required this.entries, required this.onTap});

  final List<_Entry> entries;
  final void Function(_Entry entry) onTap;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: Wrap(
        spacing: Dimensions.paddingSizeExtraSmall,
        runSpacing: Dimensions.paddingSizeExtraSmall,
        children: [
          for (final (index, entry) in entries.indexed)
            SectionPart(index: index, child: ActionChip(
              onPressed: () => onTap(entry),
              label: Text(entry.name!),
              labelStyle: Theme.of(context).textTheme.bodySmall,
              side: BorderSide(color: style.border),
              backgroundColor: style.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(style.radius * 2),
              ),
            )),
        ],
      ),
    );
  }
}

/// Dense rows — the vendor list a shopper reads rather than browses.
class _CompactList extends StatelessWidget {
  const _CompactList(
      {required this.entries, required this.onTap, this.showStats = false});

  final List<_Entry> entries;
  final void Function(_Entry entry) onTap;
  final bool showStats;

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: Column(
        children: [
          for (final (index, entry) in entries.indexed)
            SectionPart(index: index, child: InkWell(
              borderRadius: BorderRadius.circular(style.radius),
              onTap: () => onTap(entry),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    vertical: Dimensions.paddingSizeExtraSmall),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(style.radius),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: entry.image != null
                            ? CustomImageWidget(image: entry.image!, fit: BoxFit.cover)
                            : ColoredBox(color: style.surface),
                      ),
                    ),
                    const SizedBox(width: Dimensions.paddingSizeSmall),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            entry.name!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          if (showStats) _StatsLine(entry: entry),
                        ],
                      ),
                    ),
                    Icon(forwardChevron(context),
                        size: Dimensions.iconSizeSmall, color: style.mutedText),
                  ],
                ),
              ),
            )),
        ],
      ),
    );
  }
}

class _EntryLabel extends StatelessWidget {
  const _EntryLabel({required this.name, this.maxLines = 2});

  final String name;
  final int maxLines;

  static TextStyle? styleOf(BuildContext context) =>
      Theme.of(context).textTheme.bodySmall?.copyWith(
        fontWeight: FontWeight.w600,
        height: 1.15,
      );

  @override
  Widget build(BuildContext context) {
    return Text(
      name,
      maxLines: maxLines,
      textAlign: TextAlign.center,
      overflow: TextOverflow.ellipsis,
      style: styleOf(context),
    );
  }
}

class _Shimmer extends StatelessWidget {
  const _Shimmer();

  @override
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);

    return SizedBox(
      height: 108,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        itemCount: 5,
        separatorBuilder: (_, __) =>
        const SizedBox(width: Dimensions.paddingSizeSmall),
        itemBuilder: (context, index) => Container(
          height: 68,
          width: 68,
          decoration: BoxDecoration(
            color: style.surface,
            borderRadius: BorderRadius.circular(34),
          ),
        ),
      ),
    );
  }
}


/// The shop's numbers, spoken small: its rating when it has one, and how much it sells.
class _StatsLine extends StatelessWidget {
  const _StatsLine({required this.entry, this.centred = false});

  final _Entry entry;
  final bool centred;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasRating = (entry.rating ?? 0) > 0;
    final count = entry.productCount;
    if (!hasRating && count == null) return const SizedBox.shrink();

    final muted = theme.textTheme.labelSmall?.copyWith(color: theme.hintColor);

    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment:
        centred ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          if (hasRating) ...[
            const Icon(Icons.star_rate_rounded, size: 13, color: Colors.orange),
            const SizedBox(width: 1),
            Text(entry.rating!.toStringAsFixed(1), style: muted),
          ],
          if (hasRating && count != null)
            Text('  ·  ', style: muted),
          if (count != null)
            Flexible(
              child: Text(
                countedWords(context, count, 'items'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: muted,
              ),
            ),
        ],
      ),
    );
  }
}
