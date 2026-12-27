import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/shop/domain/enums/vacation_duration_type.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/shop_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// The shop a showcase is about, above the products it is selling.
///
/// The shop travels inside the section's settings as the same customer-safe
/// summary every other vendor payload carries — the app is never asked to
/// resolve a shop id it has no endpoint for, and nothing private crosses over.
class ThemeShopHeader extends StatelessWidget {
  final ThemeSectionSchema section;
  const ThemeShopHeader({super.key, required this.section});

  static const double _logo = 60;

  /// How far the shop's mark comes up over its cover.
  static const double _overlap = 34;

  ThemeSettings get _shop => section.settings.part('shop');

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

  bool _isClosed(BuildContext context) =>
      _shop.flag('temporary_close', false) ||
      ShopHelper.isVacationActive(
        context,
        startDate: _day('vacation_start_date'),
        endDate: _day('vacation_end_date'),
        vacationDurationType: _duration,
        vacationStatus: _shop.flag('vacation_status', false),
        isInHouseSeller: _shop.string('author_type') == 'admin',
      );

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

    final style = ThemeStyle.of(context);
    final settings = section.settings;
    final hasCover = settings.flag('cover', true);
    final isWide = MediaQuery.sizeOf(context).width >= 600;
    final visit = !settings.flag('view_all', true)
        ? null
        : LavkooButton(
            look: style.look,
            label: getTranslated('visit_store', context) ?? '',
            height: 48,
            onTap: _open,
          );

    return Padding(
      padding: EdgeInsets.fromLTRB(
          SectionEdge.of(context, 12), 0, SectionEdge.of(context, 12), 14),
      child: Material(
        color: style.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: style.border),
        ),
        child: InkWell(
          onTap: _open,
          child: Stack(children: [
            if (hasCover)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: AspectRatio(
                  aspectRatio: 24 / 7,
                  child: CustomImageWidget(
                      image: _picture('banner_full_url') ?? ''),
                ),
              ),
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (hasCover) const AspectRatio(aspectRatio: 24 / 7),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: hasCover
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.center,
                      children: [
                        _mark(hasCover: hasCover),
                        const SizedBox(width: 12),
                        Expanded(child: _words(context, style)),
                        if (visit != null && isWide) ...[
                          const SizedBox(width: 12),
                          IntrinsicWidth(child: visit),
                        ],
                      ],
                    ),
                    if (visit != null && !isWide) ...[
                      const SizedBox(height: 12),
                      visit,
                    ],
                  ],
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _mark({required bool hasCover}) {
    final mark = Container(
      width: _logo,
      height: _logo,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(
              color: Color(0x2E0B2E22), blurRadius: 24, offset: Offset(0, 10)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomImageWidget(image: _picture('image_full_url') ?? ''),
    );

    return !hasCover
        ? mark
        : SizedBox(
            width: _logo,
            height: _logo - _overlap,
            child: OverflowBox(
              alignment: Alignment.bottomCenter,
              minHeight: _logo,
              maxHeight: _logo,
              child: mark,
            ),
          );
  }

  Widget _words(BuildContext context, ThemeStyle style) {
    final name = section.title ?? _shop.string('name') ?? '';
    final quiet = TextStyle(color: style.mutedText, fontSize: 13, height: 1.4);
    final rating = _shop.decimal('average_rating', 0);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (section.eyebrow case final eyebrow?)
        Text(eyebrow,
            style: TextStyle(
                color: style.primary,
                fontSize: 12.5,
                height: 1.35,
                fontWeight: FontWeight.w700)),
      Row(children: [
        Flexible(
          child: Text(name,
              textDirection: directionOf(name),
              style: TextStyle(
                  color: style.textPrimary,
                  fontSize: 18,
                  height: 1.35,
                  fontWeight: style.look.typography.headingWeight)),
        ),
        // The platform vouches for its own store and no other.
        if (_shop.string('author_type') == 'admin') ...[
          const SizedBox(width: 4),
          Icon(Icons.verified_rounded,
              size: 17, color: style.look.palette.success),
        ],
      ]),
      if (section.settings.flag('stats', true))
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // A rating needs reviews behind it and a value of its own; 0.0 is a verdict no shop
              // earned.
              if (rating > 0)
                Text.rich(
                  TextSpan(children: [
                    const WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Icon(Icons.star_rate_rounded,
                          size: 17, color: BrandColors.star),
                    ),
                    TextSpan(
                      text: ' ${rating.toStringAsFixed(1)} ',
                      style: TextStyle(
                          color: style.textPrimary,
                          fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: '(${_shop.integer('review_count', 0)})'),
                  ]),
                  style: quiet,
                ),
              Text(
                  countedWords(
                      context, _shop.integer('products_count', 0), 'items'),
                  style: quiet),
              if (_isClosed(context))
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                      color: style.look.palette.surfaceAlt,
                      borderRadius: BorderRadius.circular(99)),
                  child: Text(getTranslated('closed_now', context) ?? '',
                      style: quiet.copyWith(
                          color: style.textPrimary,
                          fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ),
    ]);
  }
}
