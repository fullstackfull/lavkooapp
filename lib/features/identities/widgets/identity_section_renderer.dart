import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/category_shelves.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_products.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_card.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_list_card.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_rail.dart';
import 'package:syriapharmacy/helper/route_healper.dart';

/// The people and shops of a page: a row or a grid of them, or one with what they chose.
///
/// The server sends them inside the section, so nothing is asked for but the products of the one.
class IdentitySectionRenderer extends SectionRenderer {
  const IdentitySectionRenderer();

  static List<Identity> _peopleOf(ThemeSectionSchema section) =>
      Identity.listFrom(section.settings.raw['people']);

  static List<IdentityProductList> _listsOf(ThemeSectionSchema section) =>
      IdentityProductList.listFrom(section.settings.raw['lists']);

  @override
  List<String> get types => const ['identity_rail', 'identity_feature'];

  @override
  bool canRender(ThemeSectionSchema section) =>
      _peopleOf(section).isNotEmpty || _listsOf(section).isNotEmpty;

  @override
  Widget build(BuildContext context, ThemeSectionSchema section) =>
      section.type == 'identity_feature'
          ? _Feature(section, _peopleOf(section).first)
          : _People(section, _peopleOf(section), _listsOf(section));
}

class _People extends StatelessWidget {
  const _People(this.section, this.people, this.lists);

  final ThemeSectionSchema section;
  final List<Identity> people;

  /// The lists of products of the people, where the section shows those.
  final List<IdentityProductList> lists;

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final kind = IdentityKind.fromJson(settings.raw['people_kind']);
    final isMosaic = settings.string('style') == 'mosaic';
    final isGrid = settings.string('style') == 'grid' || isMosaic;
    final width = IdentityListCard.widthIn(MediaQuery.sizeOf(context).width);

    return ThemeSectionShell(
      section: section,
      usualTitle: kind?.title,
      trailing: kind == null || !settings.flag('view_all', true)
          ? null
          : LavkooAll(
              onTap: () => RouterHelper.getIdentitiesRoute(
                  kind: kind.kind, title: kind.title)),
      child: lists.isNotEmpty
          ? ShelfRail(
              count: lists.length,
              width: width,
              item: (index) => IdentityListCard(lists[index]))
          : isGrid
              ? Builder(
                  builder: (context) => Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: SectionEdge.of(context)),
                    child: IdentityGrid(people,
                        columns: isMosaic ? 2 : settings.integer('columns', 2),
                        isFirstLarge: isMosaic),
                  ),
                )
              : IdentityRail(people),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature(this.section, this.identity);

  final ThemeSectionSchema section;
  final Identity identity;

  static const String _asSet = 'as_set';

  /// The most a card that is no line across the page grows to, as on the website.
  static const double _widest = 420;

  /// The one the merchant asked for, which the server put on [identity], or else one made for a place of its own.
  IdentityDesign get _design =>
      (section.settings.string('card') ?? _asSet) != _asSet
          ? identity.design
          : identity.scene == null
              ? IdentityDesign.horizontalCompact
              : IdentityDesign.featuredCampaign;

  @override
  Widget build(BuildContext context) => ThemeSectionShell(
        section: section,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Builder(
            builder: (context) => Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                      maxWidth: _design.isWide ? double.infinity : _widest),
                  child: IdentityCard(identity, design: _design),
                ),
              ),
            ),
          ),
          if (section.source.isApi)
            SectionProducts(
              section: section,
              builder: (context, products) =>
                  products == null || products.isEmpty
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: LavkooRail(products: products)),
            ),
        ]),
      );
}
