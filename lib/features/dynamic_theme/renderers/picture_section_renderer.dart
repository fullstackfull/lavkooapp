import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/picture_framing.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/screen_settings.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_action_resolver.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_columns.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_products.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_film.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_emerging.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_headline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/dimensions.dart';

/// The sections that tell something with a picture: a film behind words, a brand's story, a
/// gallery, a look and what is worn in it, the steps of a routine, and one product on its own.
///
/// The pictures and the words are in the payload; the products are asked of the shop like any
/// rail's, and a section stands without them until they come.
class PictureSectionRenderer extends SectionRenderer {
  const PictureSectionRenderer();

  @override
  List<String> get types => const [
        'video_banner',
        'brand_story',
        'image_gallery',
        'shop_the_look',
        'routine',
        'featured_product',
      ];

  @override
  bool canRender(ThemeSectionSchema section) {
    final settings = section.settings;
    return switch (section.type) {
      'video_banner' => settings.string('image') != null ||
          ThemeFilm.addressOf(settings.string('video')) != null,
      'image_gallery' => _Gallery.picturesOf(section).isNotEmpty,
      'shop_the_look' => settings.string('image') != null,
      'routine' => section.blocks.isNotEmpty,
      'featured_product' => section.source.isApi,
      // A brand's story is told by its picture or by its words.
      _ => settings.string('image') != null ||
          section.title != null ||
          section.subtitle != null,
    };
  }

  @override
  Widget? build(BuildContext context, ThemeSectionSchema section) =>
      switch (section.type) {
        // Without its product there is nothing to put under the heading, nor a heading to put.
        'featured_product' => _FeaturedProduct(section: section),
        _ => ThemeSectionShell(
            section: section,
            hasHeading:
                !const {'video_banner', 'brand_story'}.contains(section.type),
            hasParts: const {'image_gallery', 'shop_the_look', 'routine'}
                .contains(section.type),
            child: switch (section.type) {
              'video_banner' => _VideoBanner(section: section),
              'image_gallery' => _Gallery(section: section),
              'shop_the_look' => _TheLook(section: section),
              'routine' => _Routine(section: section),
              _ => _BrandStory(section: section),
            },
          ),
      };
}

/// Whether there is room for a picture and its words side by side.
bool _isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= 600;

/// How high a section's own picture is: as high as was asked for on a phone, else [untouched] of
/// the wide page as far as this page's width allows.
double _heightOf(BuildContext context, ThemeSettings settings,
        {required int untouched, required double share}) =>
    (settings.forScreen(context, 'height')?.toDouble() ??
            math.min(settings.decimal('height', untouched.toDouble()),
                MediaQuery.sizeOf(context).width * share))
        .clamp(160, 900)
        .toDouble();

/// A picture and what is said about it: one over the other on a phone, side by side where there is
/// room, at the side the merchant chose.
class _Beside extends StatelessWidget {
  const _Beside(
      {required this.settings, required this.media, required this.words});

  final ThemeSettings settings;
  final Widget media;
  final Widget words;

  @override
  Widget build(BuildContext context) {
    if (!_isWide(context)) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [media, words]);
    }
    final sides = [Expanded(child: media), Expanded(child: words)];

    return Row(
      children: settings.string('media_side') == 'end'
          ? sides.reversed.toList(growable: false)
          : sides,
    );
  }
}

/// A film, or its still, that goes out into the night above what is said about it.
class _VideoBanner extends StatelessWidget {
  const _VideoBanner({required this.section});

  final ThemeSectionSchema section;

  static const Color _ivory = Color(0xFFFFFDF7);

  /// The darkness the shop's editor begins with. The words stand under the film and need none of it:
  /// what a merchant asks for beyond it deepens the film, and with less it goes out later.
  static const int _untouched = 65;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final settings = section.settings;
    final edge = SectionEdge.of(context);
    final button =
        ThemeButton.of(context, settings, usual: 'discover', isOnPicture: true);
    final side = switch (settings.string('content_position')) {
      'center' => SectionSide.center,
      'end' => SectionSide.end,
      _ => SectionSide.start,
    };
    final darkness = settings.integer('overlay', _untouched).clamp(0, 95);
    final height = _heightOf(context, settings, untouched: 520, share: 1.25);
    final film = _film(settings, darkness);
    final isSilent = section.eyebrow == null &&
        section.title == null &&
        section.subtitle == null &&
        button == null;

    Widget line(String text, double size, FontWeight weight, {Color? color}) =>
        Text(text,
            textAlign: side.linesIn(context),
            textDirection: directionOf(text),
            style: TextStyle(
                color: color ?? _ivory,
                fontSize: size,
                height: 1.4,
                fontWeight: weight));

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: edge),
      child: ClipRRect(
        borderRadius: edge == 0 ? BorderRadius.zero : look.stageCorners,
        child: isSilent
            ? SizedBox(height: height, width: double.infinity, child: film)
            : LavkooEmergingPicture(
                height: height,
                ground: LavkooEmergingPicture.night,
                fades: 72 + 60 * math.min(1, darkness / _untouched),
                picture: film,
                words: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: side.cross,
                      children: [
                        if (section.eyebrow case final eyebrow?)
                          line(eyebrow, 14, FontWeight.w700,
                              color: look.night.garden.sandBright),
                        if (section.title case final title?)
                          LavkooHeadline(title,
                              size: 30,
                              color: _ivory,
                              textAlign: side.linesIn(context)),
                        if (section.subtitle case final subtitle?)
                          Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: line(subtitle, 15.5, FontWeight.w400)),
                        if (button != null)
                          Padding(
                              padding: const EdgeInsets.only(top: 18),
                              child: button),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _film(ThemeSettings settings, int darkness) {
    final video = settings.string('video');
    final still = ThemePicture(settings: settings);
    final framing = PictureFraming.chosen([settings]);
    // Multiplied, so that a dark film gets darker and not misty.
    final veil = darkness <= _untouched
        ? const BoxDecoration()
        : BoxDecoration(
            color: LavkooEmergingPicture.night
                .withValues(alpha: (darkness - _untouched) / 100),
            backgroundBlendMode: BlendMode.multiply);

    return ThemeFilm.addressOf(video) == null
        ? DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: veil,
            child: still)
        : ThemeFilm(
            video: video!,
            still: still,
            fit: framing.fit,
            alignment: framing.alignment,
            autoplay: settings.flag('autoplay', true),
            loop: settings.flag('loop', true),
            veil: veil,
          );
  }
}

/// Whose the shop's things are: a photograph that goes over into the pane of its story, and on the
/// seam between the two the plate of the brand.
class _BrandStory extends StatelessWidget {
  const _BrandStory({required this.section});

  final ThemeSectionSchema section;

  static const Size _plate = Size(132, 68);

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final edge = SectionEdge.of(context);
    final hasPicture = settings.string('image') != null;
    final outline = RoundOutline(
        edge == 0 ? BorderRadius.zero : LavkooLook.of(context).stageCorners);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: edge),
      child: section.variant == 'over' && hasPicture
          ? _onItsPicture(context, outline)
          : LavkooPane(
              kind: PaneKind.solid,
              padding: EdgeInsets.zero,
              outline: outline,
              child: hasPicture
                  ? LavkooWindow(
                      outline: outline,
                      isDimmed: false,
                      child: _isWide(context)
                          ? _Beside(
                              settings: settings,
                              media: _picture(context),
                              words: _said(context))
                          : _underItsPicture(context))
                  : _said(context),
            ),
    );
  }

  double _height(BuildContext context) =>
      _heightOf(context, section.settings, untouched: 420, share: .85);

  Widget _picture(BuildContext context) => SizedBox(
        height: _height(context),
        child: ThemePicture(settings: section.settings),
      );

  Widget _underItsPicture(BuildContext context) {
    final plate = _markPlate();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Stack(clipBehavior: Clip.none, children: [
        LavkooGoingOver(
            into: LavkooLook.of(context).garden.paneOver,
            child: _picture(context)),
        if (plate != null)
          Positioned(
            left: 20,
            right: 20,
            bottom: -_plate.height * .4,
            child: Align(
                alignment: SectionSide.of(section.settings).place,
                heightFactor: 1,
                child: plate),
          ),
      ]),
      _said(context,
          hasPlate: false, above: plate == null ? 4 : _plate.height * .4 + 14),
    ]);
  }

  /// The words lie over the foot of the picture, and carry it down where they are many. They stand
  /// on paper and not on glass: a whole story is read here.
  Widget _onItsPicture(BuildContext context, PaneOutline outline) =>
      LavkooWindow(
        outline: outline,
        child: Stack(children: [
          Positioned.fill(child: ThemePicture(settings: section.settings)),
          Padding(
            padding: EdgeInsets.fromLTRB(16, _height(context) * .7, 16, 16),
            child: LavkooPane(
              kind: PaneKind.solid,
              padding: EdgeInsets.zero,
              child: _said(context),
            ),
          ),
        ]),
      );

  Widget? _markPlate() {
    final brand = section.settings.part('brand');
    final logo =
        section.settings.flag('logo', true) ? brand.string('image') : null;
    return logo == null
        ? null
        : Semantics(
            image: true,
            label: brand.string('name'),
            child: SizedBox.fromSize(
              size: _plate,
              child: LavkooWindow(
                outline: RoundOutline.all(20),
                isDimmed: false,
                child: LavkooMarkPlate(
                    name: brand.string('name') ?? '', mark: logo),
              ),
            ),
          );
  }

  Widget _said(BuildContext context,
      {bool hasPlate = true, double above = 20}) {
    final look = LavkooLook.of(context);
    final settings = section.settings;
    final brand = settings.part('brand');
    final side = SectionSide.of(settings);
    final plate = _markPlate();
    // The plate says whose story it is; without one the name does.
    final title =
        section.title ?? (plate == null ? brand.string('name') : null);
    final button = ThemeButton.of(
      context,
      settings,
      usual: 'discover_the_brand',
      action: brand.integer('id', 0) > 0
          ? ThemeAction(
              type: 'brand',
              id: brand.integer('id', 0),
              slug: brand.string('slug'),
              label: brand.string('name'))
          : null,
    );
    Widget words(String text, double size, double height, FontWeight weight,
            Color color) =>
        Text(text,
            textAlign: side.linesIn(context),
            textDirection: directionOf(text),
            style: TextStyle(
                fontSize: size,
                height: height,
                fontWeight: weight,
                color: color));

    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, above, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: side.cross,
          children: [
            if (hasPlate && plate != null) ...[
              plate,
              const SizedBox(height: 14),
            ],
            if (section.eyebrow case final eyebrow?)
              words(eyebrow, 14, 1.4, FontWeight.w700, look.garden.sandText),
            if (title != null)
              words(title, 24, 1.3, look.typography.headingWeight,
                  look.palette.text),
            if (section.subtitle case final subtitle?)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: words(subtitle, 15, look.typography.lineHeight,
                    FontWeight.w400, look.palette.mutedText),
              ),
            if (button != null)
              Padding(padding: const EdgeInsets.only(top: 16), child: button),
          ],
        ),
      ),
    );
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({required this.section});

  final ThemeSectionSchema section;

  static const ThemeActionResolver _actions = ThemeActionResolver();

  static List<ThemeSettings> picturesOf(ThemeSectionSchema section) => [
        for (final block in section.blocks)
          if (block.settings.string('image') != null) block.settings,
      ];

  @override
  Widget build(BuildContext context) {
    final settings = section.settings;
    final pictures = picturesOf(section);
    final side = SectionEdge.of(context);
    final gap = settings.integer('gap', 20).clamp(0, 80).toDouble();
    final columns = settings.forScreen(context, 'columns')?.clamp(1, 6) ??
        (_isWide(context) ? settings.integer('columns', 4).clamp(1, 6) : 2);

    if (section.variant == 'rail') {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: side),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (index, picture) in pictures.indexed) ...[
            if (index > 0) SizedBox(width: gap),
            SectionPart(
              index: index,
              child: SizedBox(
                // The next one is always in sight, so that the row is swiped.
                width: MediaQuery.sizeOf(context).width /
                    ((settings.forScreen(context, 'columns') ?? 1).clamp(1, 4) +
                        .4),
                child: _picture(context, picture),
              ),
            ),
          ],
        ]),
      );
    }

    if (section.variant == 'masonry') {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var column = 0; column < columns; column++) ...[
            if (column > 0) SizedBox(width: gap),
            Expanded(
              child: Column(children: [
                for (var at = column; at < pictures.length; at += columns) ...[
                  if (at >= columns) SizedBox(height: gap),
                  SectionPart(
                      index: at,
                      child: _picture(context, pictures[at], isWhole: true)),
                ],
              ]),
            ),
          ],
        ]),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: side),
      child: SectionColumns(columns: columns, gap: gap, children: [
        for (final picture in pictures) _picture(context, picture),
      ]),
    );
  }

  Widget _picture(BuildContext context, ThemeSettings picture,
      {bool isWhole = false}) {
    final style = ThemeStyle.of(context);
    final corners = BorderRadius.circular(
        section.settings.integer('corner', 18).clamp(0, 60).toDouble());
    final title = picture.string('title');
    final caption = section.settings.string('caption') ?? 'below';
    final isOver = caption == 'over' && title != null;

    final image = ClipRRect(
      borderRadius: corners,
      child: Stack(children: [
        isWhole
            ? Semantics(
                image: true,
                label: picture.string('image_alt') ?? title,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 80),
                  child: PictureFraming.chosen([section.settings]).turn(
                    context,
                    CustomImageWidget(
                      image: picture.string('image_mobile') ??
                          picture.string('image')!,
                      fit: BoxFit.fitWidth,
                      width: double.infinity,
                    ),
                  ),
                ),
              )
            : AspectRatio(
                aspectRatio: style.look.layout.imageAspect,
                child:
                    ThemePicture(settings: picture, section: section.settings),
              ),
        if (isOver)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 26, 12, 10),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  stops: [0, .7, 1],
                  colors: [
                    Color(0xE604231A),
                    Color(0xA604231A),
                    Color(0x0004231A)
                  ],
                ),
              ),
              child: _caption(context, title, Colors.white),
            ),
          ),
      ]),
    );
    final whole = title == null || caption != 'below'
        ? image
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              image,
              const SizedBox(height: 8),
              _caption(context, title, style.textPrimary),
            ],
          );
    if (!_actions.isNavigable(picture.action)) return whole;

    return Semantics(
      link: true,
      label: title == null || caption == 'none'
          ? picture.string('image_alt') ?? title
          : null,
      child: InkWell(
        borderRadius: corners,
        onTap: () => _actions.go(context, picture.action),
        child: whole,
      ),
    );
  }

  static Widget _caption(BuildContext context, String title, Color color) =>
      Text(title,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          textDirection: directionOf(title),
          textAlign: beginningOf(context),
          style: TextStyle(
              color: color,
              fontSize: 14,
              height: 1.35,
              fontWeight: FontWeight.w600));
}

/// A picture of a look with a point on each thing in it, and those things under it.
class _TheLook extends StatelessWidget {
  const _TheLook({required this.section});

  final ThemeSectionSchema section;

  static const ThemeActionResolver _actions = ThemeActionResolver();
  static const double _point = 44;

  @override
  Widget build(BuildContext context) => SectionProducts(
        section: section,
        builder: (context, products) {
          final settings = section.settings;
          final style = ThemeStyle.of(context);
          final side = SectionEdge.of(context);
          final look = SectionPart(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(side == 0 ? 0 : style.radius),
              child: AspectRatio(
                aspectRatio: 4 / 5,
                child: LayoutBuilder(
                  builder: (context, box) => Stack(children: [
                    Positioned.fill(child: ThemePicture(settings: settings)),
                    if (settings.flag('show_points', true))
                      ..._points(context, products ?? const [], box.biggest),
                  ]),
                ),
              ),
            ),
          );
          final isWide = _isWide(context);

          return Padding(
            padding: EdgeInsets.symmetric(horizontal: side),
            child: _Beside(
              settings: settings,
              media: look,
              words: products == null || products.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: isWide
                          ? const EdgeInsets.symmetric(horizontal: 16)
                          : const EdgeInsets.only(top: 16),
                      child: SectionColumns(columns: 2, gap: 10, children: [
                        for (final product in products)
                          ProductWidget(
                            productModel: product,
                            margin: 0,
                            showCartButton: settings.flag('add_to_cart', true),
                          ),
                      ]),
                    ),
            ),
          );
        },
      );

  /// A point is measured from the picture's left in every language, and goes with the picture where
  /// that is turned round.
  Iterable<Widget> _points(
      BuildContext context, List<Product> products, Size size) sync* {
    final palette = ThemeStyle.of(context).look.palette;
    final isTurned =
        PictureFraming.chosen([section.settings]).isTurned(context);

    for (final block in section.blocks) {
      final product = products
          .where((product) =>
              product.id == block.settings.integer('product_id', 0))
          .firstOrNull;
      final at = (block.settings.string('point') ?? '')
          .split(',')
          .map((share) => double.tryParse(share.trim()))
          .nonNulls
          .toList();
      if (product == null || at.length != 2) continue;

      yield Positioned(
        left: (size.width * (isTurned ? 100 - at[0] : at[0]) / 100 - _point / 2)
            .clamp(0, math.max(0, size.width - _point)),
        top: (size.height * at[1] / 100 - _point / 2)
            .clamp(0, math.max(0, size.height - _point)),
        child: Tooltip(
          message: product.name ?? '',
          excludeFromSemantics: true,
          child: Semantics(
            button: true,
            label: product.name,
            child: InkResponse(
              radius: _point / 2,
              onTap: () => _actions.go(
                context,
                ThemeAction(
                    type: 'product', id: product.id, slug: product.slug),
              ),
              child: SizedBox.square(
                dimension: _point,
                child: Center(
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.primary,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: const [
                        BoxShadow(color: Color(0x66000000), blurRadius: 8),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
  }
}

/// What to do, one step after another, with the product each step needs.
class _Routine extends StatelessWidget {
  const _Routine({required this.section});

  final ThemeSectionSchema section;

  @override
  Widget build(BuildContext context) => SectionProducts(
        section: section,
        builder: (context, products) {
          final settings = section.settings;
          final isTimeline = section.variant == 'timeline';
          final gap = settings.integer('gap', 20).clamp(0, 80).toDouble();
          final columns = isTimeline
              ? 1
              : settings
                      .forScreen(context, 'columns')
                      ?.clamp(1, _isWide(context) ? 4 : 2) ??
                  (_isWide(context)
                      ? settings.integer('columns', 3).clamp(1, 4)
                      : 1);

          return Padding(
            padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
            child: SectionColumns(
              columns: columns,
              gap: isTimeline ? 0 : gap,
              children: [
                for (final (index, block) in section.blocks.indexed)
                  isTimeline
                      ? _onTheLine(context, block.settings, index,
                          _productOf(block.settings, products), gap)
                      : _card(context, block.settings, index,
                          _productOf(block.settings, products)),
              ],
            ),
          );
        },
      );

  static Product? _productOf(ThemeSettings step, List<Product>? products) {
    final id = step.integer('product_id', 0);
    return id <= 0
        ? null
        : products?.where((product) => product.id == id).firstOrNull;
  }

  bool get _isNumbered => section.settings.flag('show_numbers', true);

  Widget _number(BuildContext context, int index) {
    final look = ThemeStyle.of(context).look;

    return Container(
      constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: look.garden.lamp,
          boxShadow: lampShade(look)),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text('${index + 1}',
            textScaler: TextScaler.noScaling,
            style: look.figure(17, color: look.garden.lampInk)),
      ),
    );
  }

  Widget _picture(BuildContext context, ThemeSettings step) => AspectRatio(
        aspectRatio: ThemeStyle.of(context).look.layout.imageAspect,
        child: ThemePicture(settings: step),
      );

  List<Widget> _words(
      BuildContext context, ThemeSettings step, Product? product) {
    final style = ThemeStyle.of(context);
    final title = step.string('title');
    final body = step.string('body');
    final hasCart = section.settings.flag('add_to_cart', false);

    return [
      if (title != null)
        Text(title,
            textDirection: directionOf(title),
            textAlign: beginningOf(context),
            style: TextStyle(
                color: style.textPrimary,
                fontSize: 18,
                height: 1.3,
                fontWeight: style.look.typography.headingWeight)),
      if (body != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(body,
              textDirection: directionOf(body),
              textAlign: beginningOf(context),
              style: TextStyle(
                  color: style.mutedText,
                  fontSize: 15,
                  height: style.look.typography.lineHeight)),
        ),
      if (product != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: LayoutBuilder(
            builder: (context, room) => ProductWidget(
              productModel: product,
              margin: 0,
              showCartButton: hasCart,
              // Its picture stands beside its name where there is room for both.
              style: room.maxWidth < 220
                  ? ProductCardStyle.standard
                  : ProductCardStyle.horizontal,
            ),
          ),
        ),
    ];
  }

  Widget _card(
      BuildContext context, ThemeSettings step, int index, Product? product) {
    final style = ThemeStyle.of(context);
    final hasPicture = step.string('image') != null;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: PaneDecoration.of(style.look),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasPicture)
            Stack(children: [
              LavkooGoingOver(
                  into: style.surface, child: _picture(context, step)),
              if (_isNumbered)
                PositionedDirectional(
                    top: 12, start: 12, child: _number(context, index)),
            ]),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!hasPicture && _isNumbered)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _number(context, index),
                  ),
                ..._words(context, step, product),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _onTheLine(BuildContext context, ThemeSettings step, int index,
      Product? product, double gap) {
    final style = ThemeStyle.of(context);
    final isLast = index == section.blocks.length - 1;

    return Stack(children: [
      if (!isLast)
        PositionedDirectional(
          start: 18,
          top: 38,
          bottom: 0,
          child:
              ColoredBox(color: style.accent, child: const SizedBox(width: 2)),
        ),
      PositionedDirectional(
        start: 0,
        top: 0,
        child: _isNumbered
            ? _number(context, index)
            : Container(
                width: 14,
                height: 14,
                margin: const EdgeInsets.all(12),
                decoration:
                    BoxDecoration(shape: BoxShape.circle, color: style.accent)),
      ),
      Padding(
        padding: EdgeInsetsDirectional.only(
            start: 54, top: 6, bottom: isLast ? 0 : gap + 8),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ..._words(context, step, product),
              if (step.string('image') != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(style.radius),
                      child: _picture(context, step),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ]);
  }
}

/// One product with what its merchant has to say about it.
class _FeaturedProduct extends StatelessWidget {
  const _FeaturedProduct({required this.section});

  final ThemeSectionSchema section;

  @override
  Widget build(BuildContext context) => SectionProducts(
        section: section,
        builder: (context, products) {
          final product = products?.firstOrNull;
          if (product == null) return const SizedBox.shrink();

          return ThemeSectionShell(
            section: section,
            child: Builder(
              builder: (context) => Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
                child: _Beside(
                  settings: section.settings,
                  media: ProductWidget(
                    productModel: product,
                    margin: 0,
                    style: ProductCardStyle.large,
                    showBrand: section.settings.flag('show_brand', true),
                    showRating: section.settings.flag('show_rating', true),
                    showCartButton: section.settings.flag('add_to_cart', true),
                  ),
                  words: _words(context, product),
                ),
              ),
            ),
          );
        },
      );

  Widget _words(BuildContext context, Product product) {
    final style = ThemeStyle.of(context);
    final text = section.settings.string('text');
    final button = ThemeButton.of(
      context,
      ThemeSettings.empty,
      usual: 'view_details',
      kind: ThemeButtonKind.outline,
      action: ThemeAction(type: 'product', id: product.id, slug: product.slug),
    );

    return Padding(
      padding: _isWide(context)
          ? const EdgeInsets.symmetric(
              horizontal: Dimensions.paddingSizeExtraLarge)
          : const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (text != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(text,
                  textDirection: directionOf(text),
                  textAlign: beginningOf(context),
                  style: TextStyle(
                      color: style.textPrimary,
                      fontSize: 15.5,
                      height: style.look.typography.lineHeight)),
            ),
          if (button != null) button,
        ],
      ),
    );
  }
}
