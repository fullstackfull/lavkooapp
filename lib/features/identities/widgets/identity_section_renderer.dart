import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_products.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_card.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_rail.dart';
import 'package:syriapharmacy/helper/route_healper.dart';

/// The people and shops of a page: a row or a grid of them, or one with what they chose.
///
/// The server sends them inside the section, so nothing is asked for but the products of the one.
class IdentitySectionRenderer extends SectionRenderer {
  const IdentitySectionRenderer();

  static List<Identity> _peopleOf(ThemeSectionSchema section) =>
      Identity.listFrom(section.settings.raw['people']);

  @override
  List<String> get types => const ['identity_rail', 'identity_feature'];

  @override
  bool canRender(ThemeSectionSchema section) => _peopleOf(section).isNotEmpty;

  @override
  Widget build(BuildContext context, ThemeSectionSchema section) =>
      section.type == 'identity_feature'
          ? _Feature(section, _peopleOf(section).first)
          : _People(section, _peopleOf(section));
}

class _People extends StatelessWidget {
  const _People(this.section, this.people);

  final ThemeSectionSchema section;
  final List<Identity> people;

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final kind = IdentityKind.fromJson(settings.raw['people_kind']);
    final isGrid = settings.string('style') == 'grid';

    return ThemeSectionShell(
      section: section,
      usualTitle: kind?.title,
      trailing: kind == null || !settings.flag('view_all', true)
          ? null
          : LavkooAll(
              onTap: () => RouterHelper.getIdentitiesRoute(
                  kind: kind.kind, title: kind.title)),
      child: isGrid
          ? Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
              child:
                  IdentityGrid(people, columns: settings.integer('columns', 2)),
            )
          : IdentityRail(people),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature(this.section, this.identity);

  final ThemeSectionSchema section;
  final Identity identity;

  @override
  Widget build(BuildContext context) => ThemeSectionShell(
        section: section,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
            child: IdentityCard(identity,
                design: identity.scene == null
                    ? IdentityDesign.horizontalCompact
                    : IdentityDesign.featuredCampaign),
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
