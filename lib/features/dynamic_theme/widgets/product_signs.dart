import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The words a merchant wrote for the cards of some products. They inform and nothing else: no
/// price and no basket reads them. One button holds them, and it opens what they mean.
class ProductSigns extends StatelessWidget {
  const ProductSigns._({required this.look, required this.signs});

  static const String type = 'product_signs';

  /// The same as on the website.
  static const int most = 2;

  final LavkooLook look;
  final List<ThemeSettings> signs;

  /// Those of [product], or null where it has none now.
  static ProductSigns? of(
      BuildContext context, LavkooLook look, Product product) {
    final sections = context
        .select<DynamicThemeController?, List<ThemeSectionSchema>?>(
            (theme) => theme?.headerSections);
    final signs = [
      for (final section in sections ?? const <ThemeSectionSchema>[])
        if (section.type == type)
          for (final block in section.blocks)
            if (_runsNow(block.settings) && _isMeant(block.settings, product))
              block.settings,
    ].take(most).toList();

    return signs.isEmpty ? null : ProductSigns._(look: look, signs: signs);
  }

  static bool _runsNow(ThemeSettings sign) {
    final starts = DateTime.tryParse(sign.string('starts_on') ?? '');
    final ends = DateTime.tryParse(sign.string('ends_on') ?? '');
    final now = DateTime.now();

    return sign.string('text') != null &&
        (starts == null || !starts.isAfter(now)) &&
        (ends == null || ends.isAfter(now));
  }

  static bool _isMeant(ThemeSettings sign, Product product) =>
      sign.ids('product_ids').contains(product.id) ||
      sign.ids('brand_ids').contains(product.brandId) ||
      (product.categoryIds ?? const <CategoryIds>[]).any(
          (department) => sign.ids('category_ids').contains(department.id));

  @override
  Widget build(BuildContext context) {
    void open() => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => ThemeStyle(
              fallback: Theme.of(context), child: _Meaning(signs: signs)),
        );

    return Semantics(
      button: true,
      label: signs.map((sign) => sign.string('text')).join('، '),
      hint: getTranslated('about_this_sign', context),
      excludeSemantics: true,
      onTap: open,
      child: InkWell(
        onTap: open,
        borderRadius: BorderRadius.circular(13),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (index, sign) in signs.indexed)
                  Padding(
                      padding: EdgeInsets.only(top: index > 0 ? 4 : 0),
                      child: _Sign(look: look, sign: sign)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Sign extends StatelessWidget {
  const _Sign({required this.look, required this.sign, this.size = 11.5});

  final LavkooLook look;
  final ThemeSettings sign;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = look.palette;
    final (ground, ink) = switch (sign.string('tone')) {
      'accent' => (palette.accent, palette.onAccent),
      'highlight' => (palette.highlight, look.experience.light.text),
      'light' => (look.experience.light.surface, look.experience.light.text),
      _ => (palette.primary, palette.onPrimary),
    };

    return Container(
      padding: EdgeInsets.symmetric(horizontal: size * .85, vertical: 3),
      decoration: BoxDecoration(
        color: ground,
        borderRadius: BorderRadius.circular(size + 2),
        border: sign.string('tone') == 'light'
            ? Border.all(color: palette.border)
            : null,
      ),
      child: Text(sign.string('text')!,
          maxLines: size > 12 ? null : 2,
          overflow: size > 12 ? null : TextOverflow.ellipsis,
          style: textBold.copyWith(fontSize: size, height: 1.5, color: ink)),
    );
  }
}

/// What each of the signs means, in the words of the merchant.
class _Meaning extends StatelessWidget {
  const _Meaning({required this.signs});

  final List<ThemeSettings> signs;

  @override
  Widget build(BuildContext context) {
    final look = ThemeStyle.of(context).look;

    return LavkooSheet(rows: [
      for (final (index, sign) in signs.indexed)
        Padding(
          padding: EdgeInsets.fromLTRB(20, index > 0 ? 28 : 0, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (sign.string('image') != null) ...[
                ClipRRect(
                  borderRadius: look.cardCorners,
                  child: AspectRatio(
                      aspectRatio: 16 / 9, child: ThemePicture(settings: sign)),
                ),
                const SizedBox(height: 16),
              ],
              _Sign(look: look, sign: sign, size: 15),
              if (sign.string('body') case final terms?)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(terms,
                      style: textRegular.copyWith(
                          fontSize: 14.5,
                          height: 1.8,
                          color: look.palette.text)),
                ),
              if (ThemeButton.of(context, sign,
                      usual: getTranslated('see_more', context) ?? '')
                  case final button?)
                Padding(
                    padding: const EdgeInsets.only(top: 18), child: button),
            ],
          ),
        ),
    ]);
  }
}

/// They stand on the cards of the products, and nothing of them on the page they came with.
class ProductSignsRenderer extends SectionRenderer {
  const ProductSignsRenderer();

  @override
  List<String> get types => const [ProductSigns.type];

  @override
  bool canRender(ThemeSectionSchema section) => false;

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) => null;
}
