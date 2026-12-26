import 'package:syriapharmacy/common/basewidget/crossed_out_text.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_card_photos.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_shade_picker.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/product_photo.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What a badge on a product's photo is about, which decides its colour.
enum BadgeRole { saving, fresh }

/// A product in the shop's look: `signature` is a floating card, `framed` has a drawn frame, and
/// `minimal` leaves both out. The photo reaches the edge of the card, as on the website.
///
/// It draws and nothing else. What a tap, the heart and the basket do belongs to the `ProductWidget`
/// that fills it in. No glass and no blur here: there is one of these per product.
class LavkooProductCard extends StatelessWidget {
  const LavkooProductCard({
    super.key,
    required this.look,
    required this.heroTag,
    required this.photoKey,
    required this.photo,
    required this.name,
    required this.meta,
    required this.isRated,
    required this.price,
    required this.heart,
    required this.onTap,
    this.oldPrice,
    this.saving,
    this.badge,
    this.action,
    this.morePhotos = const [],
    this.shades = const [],
    this.shadePicker,
    this.signs,
    this.isSoldOut = false,
    this.keepsActionRoom = false,
    this.isLarge = false,
    this.isCompact = false,
    this.isRow = false,
  });

  final LavkooLook look;
  final String heroTag;
  final GlobalKey photoKey;
  final String photo;

  /// The product's further photos, in the look that lets them be swiped.
  final List<String> morePhotos;
  final String name;
  final String meta;
  final bool isRated;
  final String price;
  final String? oldPrice;
  final String? saving;
  final (String, BadgeRole)? badge;
  final Widget heart;
  final Widget? action;
  final VoidCallback onTap;

  /// The colours it comes in, one for each, null where its code is not one that can be drawn.
  final List<Color?> shades;

  /// The same to choose from, in the look that asks for it.
  final Widget? shadePicker;

  /// What the shop wrote for this product, under the badge.
  final Widget? signs;
  final bool isSoldOut;

  /// Leaves the button's place empty when there is nothing to do, so that a sold out product's photo
  /// is the size of its neighbours'.
  final bool keepsActionRoom;
  final bool isLarge;
  final bool isCompact;

  /// Photo beside the words, for a list read from top to bottom.
  final bool isRow;

  static const double actionHeight = 48;
  static const double _wordsPadding = 10;

  /// The height a card of [width] needs, words at the size the reader asked for.
  static double heightOf(BuildContext context, LavkooLook look, double width,
      {bool isCompact = false, bool hasAction = true}) {
    return width / look.layout.imageAspect +
        _wordsHeight(context, isCompact: isCompact) +
        (_hasPicker(look) && !isCompact ? LavkooShadePicker.height : 0) +
        (hasAction && !isCompact ? actionHeight : 0) +
        _wordsPadding * 2;
  }

  static bool _hasPicker(LavkooLook look) =>
      look.components.shades == LookShades.pick;

  /// Between the last line of the words and what can be pressed under them.
  static const double _aboveTheAction = 4;

  /// Every line a card may have is always given its room, so the prices and the buttons of a row
  /// stand level whatever each product has. The room a product does not use lies above its price.
  static double _wordsHeight(BuildContext context, {required bool isCompact}) {
    final scaler = MediaQuery.textScalerOf(context);
    return scaler.scale(11) * 1.35 +
        2 +
        scaler.scale(13.5) * 1.3 * 2 +
        4 +
        scaler.scale(17) * 1.3 +
        (isCompact ? 0 : scaler.scale(11.5) * 1.3 + 2 + _aboveTheAction);
  }

  @override
  Widget build(BuildContext context) =>
      isRow ? _row(context) : _column(context);

  Widget _column(BuildContext context) {
    final style = look.components.productCard;
    final isBare = style == LookProductCard.minimal;
    final photoCorners = switch (style) {
      LookProductCard.minimal => look.cardCorners,
      LookProductCard.signature ||
      LookProductCard.framed =>
        BorderRadius.vertical(
            top: Radius.circular(
                (look.shape.radiusCard - 1).clamp(0, double.infinity))),
    };
    final picture = _photo(context, photoCorners);

    return DecoratedBox(
      decoration: switch (style) {
        LookProductCard.signature => look.card,
        LookProductCard.minimal => const BoxDecoration(),
        LookProductCard.framed => BoxDecoration(
            color: look.palette.surface,
            borderRadius: look.cardCorners,
            border: Border.all(color: look.palette.border, width: 1.2)),
      },
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: look.cardCorners,
          onTap: onTap,
          child: LayoutBuilder(
            builder: (context, box) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (box.hasBoundedHeight)
                  Expanded(child: picture)
                else
                  AspectRatio(
                      aspectRatio: look.layout.imageAspect, child: picture),
                Padding(
                  padding: EdgeInsets.symmetric(
                      horizontal: isBare ? 4 : _wordsPadding,
                      vertical: _wordsPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: _wordsHeight(context, isCompact: isCompact),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: _words(context, hasRoomForOld: !isCompact),
                        ),
                      ),
                      if (!isCompact &&
                          (shadePicker != null ||
                              _hasPicker(look) && box.hasBoundedHeight))
                        SizedBox(
                            height: LavkooShadePicker.height,
                            child: shadePicker),
                      if (!isCompact &&
                          (action != null ||
                              keepsActionRoom && box.hasBoundedHeight))
                        SizedBox(height: actionHeight, child: action),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context) => DecoratedBox(
        decoration: look.card,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: look.cardCorners,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                SizedBox.square(
                  dimension: 104,
                  child: _photo(context, look.innerCorners, hasHeart: false),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ..._words(context, hasRoomForOld: true, isLoose: true),
                      if (shadePicker != null) shadePicker!,
                    ],
                  ),
                ),
                Column(children: [heart, if (action != null) action!]),
              ]),
            ),
          ),
        ),
      );

  List<Widget> _words(BuildContext context,
      {required bool hasRoomForOld, bool isLoose = false}) {
    final palette = look.palette;
    final scaler = MediaQuery.textScalerOf(context);
    final hasMeta = isRated || meta.isNotEmpty;

    return [
      if (hasMeta) ...[
        SizedBox(
          height: scaler.scale(11) * 1.35,
          child: Row(children: [
            if (isRated) ...[
              Icon(Icons.star_rounded,
                  size: scaler.scale(12), color: palette.warning),
              const SizedBox(width: 3),
            ],
            Flexible(
              child: Text(meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textRegular.copyWith(
                      fontSize: 11, height: 1.35, color: palette.mutedText)),
            ),
          ]),
        ),
        const SizedBox(height: 2),
      ],
      SizedBox(
        height: isLoose ? null : scaler.scale(13.5) * 1.3 * 2,
        child: Text(name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textMedium.copyWith(
                fontSize: 13.5, height: 1.3, color: palette.text)),
      ),
      SizedBox(
          height: hasMeta || isLoose ? 4 : 4 + scaler.scale(11) * 1.35 + 2),
      SizedBox(
        height: scaler.scale(17) * 1.3,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(price,
              maxLines: 1,
              style: robotoBold.copyWith(
                  fontSize: isLarge ? 18 : 16.5, color: palette.primary)),
        ),
      ),
      if (hasRoomForOld) ...[
        const SizedBox(height: 2),
        SizedBox(
          height: scaler.scale(11.5) * 1.3,
          child: oldPrice == null
              ? null
              : Row(children: [
                  Flexible(
                    child: CrossedOutText(oldPrice!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textRegular.copyWith(
                            fontSize: 11.5,
                            height: 1.3,
                            color: palette.mutedText)),
                  ),
                  if (saving != null && isRow)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 6),
                      child: Text(saving!,
                          textDirection: TextDirection.ltr,
                          style: textBold.copyWith(
                              fontSize: 11.5,
                              height: 1.3,
                              color: palette.error)),
                    ),
                ]),
        ),
      ],
    ];
  }

  Widget _photo(BuildContext context, BorderRadius corners,
      {bool hasHeart = true}) {
    final palette = look.palette;

    return ClipRRect(
      borderRadius: corners,
      child: Stack(fit: StackFit.expand, children: [
        ColoredBox(
          color: palette.surfaceAlt,
          child: LavkooCardPhotos(
            firstAddress: photo,
            more: morePhotos,
            first: SharedPhoto(
              tag: heroTag,
              child: CustomImageWidget(
                  key: photoKey, image: photo, fit: BoxFit.contain),
            ),
          ),
        ),
        if (isSoldOut)
          ColoredBox(
            color: palette.surface.withValues(alpha: .62),
            child: Center(
              child: _Tag(
                text: getTranslated('out_of_stock', context) ?? '',
                color: palette.text,
                ink: palette.background,
                corners: BorderRadius.circular(99),
              ),
            ),
          ),
        if (badge != null)
          PositionedDirectional(
            top: look.components.badge == LookBadge.corner ? 0 : 8,
            start: look.components.badge == LookBadge.corner ? 0 : 8,
            child: _badge(context, badge!),
          ),
        if (signs case final signs?)
          PositionedDirectional(
            top: badge == null ? 2 : 32,
            start: 4,
            end: badge == null ? 48 : 4,
            child: Align(
                alignment: AlignmentDirectional.topStart,
                heightFactor: 1,
                child: signs),
          ),
        // One colour is no choice, and what is sold out offers none.
        if (shades.length > 1 &&
            !isSoldOut &&
            !_hasPicker(look) &&
            look.components.shades != LookShades.none)
          PositionedDirectional(
              bottom: 8,
              start: 8,
              end: 8,
              child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  heightFactor: 1,
                  child: _Shades(look: look, shades: shades))),
        if (hasHeart) PositionedDirectional(top: 0, end: 0, child: heart),
      ]),
    );
  }

  Widget _badge(BuildContext context, (String, BadgeRole) badge) {
    final palette = look.palette;
    final (text, role) = badge;
    final (color, ink) = switch (role) {
      BadgeRole.saving => (palette.highlight, look.experience.light.text),
      BadgeRole.fresh => (palette.primary, palette.onPrimary),
    };

    return switch (look.components.badge) {
      LookBadge.pill => _Tag(
          text: text,
          color: color,
          ink: ink,
          corners: BorderRadius.circular(99)),
      LookBadge.soft => _Tag(
          text: text,
          color: Color.lerp(palette.surface, color, .22)!,
          ink: palette.text,
          corners: BorderRadius.circular(8)),
      LookBadge.corner => _Tag(
          text: text,
          color: color,
          ink: ink,
          corners: BorderRadiusDirectional.only(
                  bottomEnd: Radius.circular(look.innerCorners.topLeft.x))
              .resolve(Directionality.of(context))),
    };
  }
}

class _Shades extends StatelessWidget {
  const _Shades({required this.look, required this.shades});

  static const int _mostDots = 4;

  final LavkooLook look;
  final List<Color?> shades;

  @override
  Widget build(BuildContext context) {
    final palette = look.palette;
    final told = '${getTranslated('shades', context) ?? ''}: ${shades.length}';
    final letters =
        textMedium.copyWith(fontSize: 11, height: 1.5, color: palette.text);
    final drawn = shades.nonNulls.take(_mostDots).toList();
    final more = shades.length - drawn.length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: palette.surface.withValues(alpha: .94),
          borderRadius: BorderRadius.circular(99)),
      child: look.components.shades == LookShades.count
          ? Text(told,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: letters)
          : Semantics(
              label: told,
              excludeSemantics: true,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (final (index, shade) in drawn.indexed)
                  Container(
                    width: 14,
                    height: 14,
                    margin:
                        EdgeInsetsDirectional.only(start: index > 0 ? 4 : 0),
                    decoration: BoxDecoration(
                        color: shade,
                        shape: BoxShape.circle,
                        border: Border.all(color: palette.border)),
                  ),
                if (more > 0)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 6),
                    child: Text('+$more',
                        textDirection: TextDirection.ltr,
                        style: letters.copyWith(fontWeight: FontWeight.w700)),
                  ),
              ]),
            ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.text,
    required this.color,
    required this.ink,
    required this.corners,
  });

  final String text;
  final Color color;
  final Color ink;
  final BorderRadius corners;

  /// "−15%" and "#1" are read from the left in every language, with the sign before the number.
  static final RegExp _isANumber = RegExp(r'^[#−\d%]+$');

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: color, borderRadius: corners),
        child: Text(text,
            maxLines: 1,
            textDirection: _isANumber.hasMatch(text) ? TextDirection.ltr : null,
            style: textBold.copyWith(fontSize: 11, height: 1.3, color: ink)),
      );
}

/// Less and more of what is already in the basket, each side of the count.
class LavkooStepper extends StatelessWidget {
  const LavkooStepper({
    super.key,
    required this.look,
    required this.quantity,
    required this.isRemoving,
    required this.isBusy,
    required this.onLess,
    required this.onMore,
  });

  final LavkooLook look;
  final int quantity;

  /// The next step down takes the product out of the basket.
  final bool isRemoving;

  /// The server is being asked: the count stays the one it last confirmed.
  final bool isBusy;
  final VoidCallback onLess;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final palette = look.palette;
    final words = getTranslated('quantity', context) ?? '';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(look.shape.radiusButton),
      ),
      child: Row(children: [
        _step(
          '$words -',
          isRemoving ? Icons.delete_outline_rounded : Icons.remove_rounded,
          isRemoving ? palette.error : palette.text,
          onLess,
        ),
        Expanded(
          child: Center(
            child: AnimatedOpacity(
              duration: LavkooMotion.of(context).duration * .4,
              opacity: isBusy ? .45 : 1,
              child: Text('$quantity',
                  style:
                      robotoBold.copyWith(fontSize: 15, color: palette.text)),
            ),
          ),
        ),
        _step('$words +', Icons.add_rounded, palette.primary, onMore),
      ]),
    );
  }

  Widget _step(String label, IconData icon, Color color, VoidCallback onTap) =>
      Semantics(
        button: true,
        label: label,
        child: InkResponse(
          radius: 24,
          onTap: onTap,
          child: SizedBox(
              width: 48, height: 48, child: Icon(icon, size: 19, color: color)),
        ),
      );
}
