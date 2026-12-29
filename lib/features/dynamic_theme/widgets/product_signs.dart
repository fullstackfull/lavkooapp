import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_whole_words.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The words a merchant wrote for the cards of some products. They inform and nothing else: no
/// price and no basket reads them. One button holds them, and it opens what they mean.
class ProductSigns extends StatelessWidget {
  const ProductSigns._(
      {required this.look,
      required this.signs,
      required this.photo,
      this.shown = most});

  static const String type = 'product_signs';

  /// The same as on the website.
  static const int most = 2;

  final LavkooLook look;
  final List<ThemeSettings> signs;

  /// The photograph of the product that wears them.
  final String? photo;

  /// How many of them are written out. What a touch opens has them all.
  final int shown;

  /// These on a photograph so narrow that two of them would hide what it shows.
  ProductSigns get onNarrow =>
      ProductSigns._(look: look, signs: signs, photo: photo, shown: 1);

  /// Those of [product], or null where it has none now.
  static ProductSigns? of(
      BuildContext context, LavkooLook look, Product product) {
    final sections =
        context.select<DynamicThemeController?, List<ThemeSectionSchema>?>(
            (theme) => theme?.headerSections);
    final signs = [
      for (final section in sections ?? const <ThemeSectionSchema>[])
        if (section.type == type)
          for (final block in section.blocks)
            if (_runsNow(block.settings) && _isMeant(block.settings, product))
              block.settings,
    ].take(most).toList();

    return signs.isEmpty
        ? null
        : ProductSigns._(
            look: look, signs: signs, photo: product.thumbnailFullUrl?.path);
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
              fallback: Theme.of(context),
              child: _Meaning(signs: signs, photo: photo)),
        );

    return Semantics(
      button: true,
      label: oneAfterAnother(
          context, signs.map((sign) => sign.string('text') ?? '')),
      hint: getTranslated('about_this_sign', context),
      excludeSemantics: true,
      onTap: open,
      child: InkWell(
        onTap: open,
        borderRadius: BorderRadius.circular(13),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(4, 4, 0, 4),
            // Letters larger still would cover the product. They are as large as the reader wants them in what a touch opens.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.1,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (index, sign) in signs.take(shown).indexed)
                    Padding(
                        padding: EdgeInsets.only(top: index > 0 ? 4 : 0),
                        child: _Sign(look: look, sign: sign, maxLines: 2)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Sign extends StatelessWidget {
  const _Sign(
      {required this.look, required this.sign, this.size = 13, this.maxLines});

  final LavkooLook look;
  final ThemeSettings sign;
  final double size;

  /// None where all of its words are to be read.
  final int? maxLines;

  static const double _least = .85;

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
      padding: EdgeInsets.symmetric(horizontal: size * .7, vertical: 3),
      decoration: BoxDecoration(
        color: ground,
        borderRadius: BorderRadius.circular(size + 2),
        border: sign.string('tone') == 'light'
            ? Border.all(color: palette.border)
            : null,
      ),
      child: LavkooWholeWords(
        Text(sign.string('text')!,
            maxLines: maxLines,
            overflow: maxLines == null ? null : TextOverflow.ellipsis,
            style: textBold.copyWith(fontSize: size, height: 1.5, color: ink)),
        least: _least,
      ),
    );
  }
}

/// The key to the signs, as a map has one: the product as it stands in the shop with its signs on it, and under it each sign with the line
/// that leads to what it means, in the words of the merchant.
class _Meaning extends StatelessWidget {
  const _Meaning({required this.signs, required this.photo});

  final List<ThemeSettings> signs;
  final String? photo;

  @override
  Widget build(BuildContext context) => LavkooSheet(rows: [
        if (photo case final photo?) _WornBy(photo: photo, signs: signs),
        for (final sign in signs) _Explained(sign),
      ]);
}

/// The product in its niche, with its signs hung over the edge.
class _WornBy extends StatelessWidget {
  const _WornBy({required this.photo, required this.signs});

  final String photo;
  final List<ThemeSettings> signs;

  static const Size _niche = Size(148, 180);
  static const double _over = 34;

  @override
  Widget build(BuildContext context) {
    final look = ThemeStyle.of(context).look;

    return ExcludeSemantics(
      child: Center(
        child: SizedBox(
          width: _niche.width + _over * 2,
          height: _niche.height,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox.fromSize(
              size: _niche,
              child: LavkooWindow(
                outline: const NicheOutline(foot: 18),
                child: CustomImageWidget(image: photo),
              ),
            ),
            PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final sign in signs)
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: _Sign(look: look, sign: sign),
                    ),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// One sign, and what its merchant wrote about it.
class _Explained extends StatelessWidget {
  const _Explained(this.sign);

  final ThemeSettings sign;

  @override
  Widget build(BuildContext context) {
    final look = ThemeStyle.of(context).look;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Flexible(child: _Sign(look: look, sign: sign, size: 15)),
            const SizedBox(width: 12),
            Expanded(
                child: Divider(
                    height: 1, thickness: 1, color: look.garden.strongLine)),
          ]),
          if (sign.string('body') case final terms?)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(terms,
                  textDirection: directionOf(terms),
                  textAlign: beginningOf(context),
                  style: textRegular.copyWith(
                      fontSize: 15, height: 1.8, color: look.palette.text)),
            ),
          if (sign.string('image') != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: ClipRRect(
                borderRadius: look.innerCorners,
                child: AspectRatio(
                    aspectRatio: 16 / 9, child: ThemePicture(settings: sign)),
              ),
            ),
          if (ThemeButton.of(context, sign,
                  usual: getTranslated('see_more', context) ?? '')
              case final button?)
            Padding(padding: const EdgeInsets.only(top: 18), child: button),
        ],
      ),
    );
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
