import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_review.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/shop/domain/enums/vacation_duration_type.dart';
import 'package:syriapharmacy/features/shop/widgets/seller_card.dart';
import 'package:syriapharmacy/features/shop/widgets/shop_front.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/light_on_the_floor.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The shop a showcase is about, as its front in the street, above the products it is selling.
///
/// The shop travels inside the section's settings as the same customer-safe
/// summary every other vendor payload carries — the app is never asked to
/// resolve a shop id it has no endpoint for, and nothing private crosses over.
class ThemeShopHeader extends StatelessWidget {
  final ThemeSectionSchema section;
  const ThemeShopHeader({super.key, required this.section});

  /// How high the window of the shop is, with its cover in it and without.
  static const double _window = 158;
  static const double _bareWindow = 84;
  static const double _widest = 720;

  ThemeSettings get _shop => section.settings.part('shop');

  bool get _isOfficial => _shop.string('author_type') == 'admin';

  /// A picture of the shop, which the server sends with whether it is there at all.
  String? _picture(String key) {
    final picture = _shop.part(key);
    if (picture.raw.isEmpty) return _shop.string(key);
    return picture.integer('status', 200) == 200
        ? picture.string('path')
        : null;
  }

  DateTime? _day(String key) => DateTime.tryParse(_shop.string(key) ?? '');

  VacationDurationType? get _duration => VacationDurationType.values
      .where((kind) => kind.value == _shop.string('vacation_duration_type'))
      .firstOrNull;

  /// What stands on its door while nobody can order there.
  String? _shut(BuildContext context) => _shop.flag('temporary_close', false)
      ? getTranslated('closed_now', context)
      : ShopHelper.shutWords(context,
          isClosed: false,
          isAway: ShopHelper.isVacationActive(
            context,
            startDate: _day('vacation_start_date'),
            endDate: _day('vacation_end_date'),
            vacationDurationType: _duration,
            vacationStatus: _shop.flag('vacation_status', false),
            isInHouseSeller: _isOfficial,
          ),
          until: _day('vacation_end_date'),
          vacationDurationType: _duration,
          isInHouseSeller: _isOfficial);

  void _open() => RouterHelper.getTopSellerRoute(
        action: RouteAction.push,
        slug: _shop.string('slug'),
        sellerId: _shop.integer('seller_id', 0),
        temporaryClose: _shop.flag('temporary_close', false),
        vacationStatus: _shop.flag('vacation_status', false),
        vacationEndDate: _day('vacation_end_date'),
        vacationStartDate: _day('vacation_start_date'),
        vacationDurationType: _duration,
        name: _shop.string('name'),
        banner: _picture('banner_full_url'),
        image: _picture('image_full_url'),
      );

  @override
  Widget build(BuildContext context) {
    if (_shop.raw.isEmpty) return const SizedBox.shrink();

    final look = LavkooLook.of(context);
    final settings = section.settings;
    final hasCover = settings.flag('cover', true);
    final shut = _shut(context);
    final name = section.title ?? _shop.string('name') ?? '';
    final edge = SectionEdge.of(context, 12);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _widest),
        child: Padding(
          padding: EdgeInsets.fromLTRB(edge, 0, edge, 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (section.eyebrow case final eyebrow?)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Text(eyebrow,
                    textDirection: directionOf(eyebrow),
                    textAlign: TextAlign.center,
                    style: textMedium.copyWith(
                        fontSize: 14,
                        height: 1.4,
                        color: look.garden.sandText)),
              ),
            LavkooPress(
              onTap: _open,
              outline: RoundOutline.all(24),
              gives: .985,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ShopFront(
                      name: name,
                      cover:
                          (hasCover ? _picture('banner_full_url') : null) ?? '',
                      mark: _picture('image_full_url') ?? '',
                      isOfficial: _isOfficial,
                      shut: shut,
                      window: hasCover ? _window : _bareWindow,
                      nameSize: 23,
                    ),
                    LightOnTheFloor(height: 22, strength: shut == null ? 1 : 0),
                  ]),
            ),
            _BeforeTheDoor(
              shop: _shop,
              hasStats: settings.flag('stats', true),
              onVisit: settings.flag('view_all', true) ? _open : null,
            ),
          ]),
        ),
      ),
    );
  }
}

/// What others gave the shop and how much it sells, and the way in, on the pavement before it.
class _BeforeTheDoor extends StatelessWidget {
  const _BeforeTheDoor(
      {required this.shop, required this.hasStats, required this.onVisit});

  final ThemeSettings shop;
  final bool hasStats;
  final VoidCallback? onVisit;

  @override
  Widget build(BuildContext context) {
    final rating = shop.decimal('average_rating', 0);
    final reviews = shop.integer('review_count', 0);
    final products = shop.integer('products_count', 0);
    final facts = [
      // A rating needs reviews behind it: 0.0 is a verdict no shop earned.
      if (hasStats && rating > 0)
        LavkooRated(average: rating.toDouble(), reviews: reviews),
      if (hasStats && products > 0)
        ShopFact(
            icon: Icons.inventory_2_outlined,
            label: countedWords(context, products, 'items',
                written: NumberFormat.compact().format(products))),
    ];
    if (facts.isEmpty && onVisit == null) return const SizedBox.shrink();

    final told = Wrap(
        spacing: 16,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: facts);
    final wayIn = onVisit == null
        ? null
        : LavkooButton(
            look: LavkooLook.of(context),
            label: getTranslated('visit_store', context) ?? '',
            height: 46,
            air: 22,
            onTap: onVisit!,
          );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: hasLargeLetters(context) || facts.isEmpty
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (facts.isNotEmpty) told,
              if (wayIn != null)
                Padding(
                    padding: EdgeInsets.only(top: facts.isEmpty ? 0 : 12),
                    child: wayIn),
            ])
          : Row(children: [
              Expanded(child: told),
              if (wayIn != null) ...[
                const SizedBox(width: 12),
                IntrinsicWidth(child: wayIn),
              ],
            ]),
    );
  }
}
