import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_card_photos.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_shade_picker.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/common/page/lavkoo_photo_tile.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/product_photo.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What a badge on a product's photo is about, which decides its colour.
enum BadgeRole { saving, fresh }

/// A product in the shop's look.
///
/// `signature` is a pane whose photograph reaches its edge and goes over into it, with what is done
/// with the product in the corner of the photograph; `minimal` is a niche with the words under it on
/// the page itself; `framed` sets the photograph into a pane and has a button of its own. The large
/// card of a signature look is a photograph with the night under its words.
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
    required this.price,
    required this.heart,
    required this.onTap,
    this.rating,
    this.sellers,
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

  /// Whose it is, on the line above the name.
  final String meta;

  /// What customers gave it, and how many of them.
  final (String, String)? rating;

  /// How many sell it, where it is more than one.
  final String? sellers;
  final String price;
  final String? oldPrice;
  final String? saving;
  final (String, BadgeRole)? badge;
  final Widget heart;

  /// What is done with the product: in the corner of its photograph, or under its words where the
  /// card [writesItsAction].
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
  static const double _aboveTheAction = 8;

  /// Between the edge of a card and what lies in the corners of its photograph.
  static const double _corner = 2;

  /// What the heart in the other corner takes of the photograph's width.
  static const double _besideTheHeart = 44;

  static const double _metaSize = 13;
  static const double _nameSize = 14.5;
  static const double _priceSize = 19;
  static const double _line = 1.3;

  /// The widest a rating is written beside the brand.
  static const double _ratingMost = 104;
  static const double _besideTheMaker = 6;

  /// Whether a card of this look has a button with words under its own, and not a round one in the
  /// corner of its photograph.
  static bool writesItsAction(LavkooLook look, {bool isLarge = false}) =>
      isLarge || look.components.productCard == LookProductCard.framed;

  static bool _hasPicker(LavkooLook look) =>
      look.components.shades == LookShades.pick;

  static bool _isATile(LavkooLook look, {required bool isLarge}) =>
      isLarge && look.components.productCard == LookProductCard.signature;

  /// The height a card of [width] needs, words at the size the reader asked for.
  static double heightOf(BuildContext context, LavkooLook look, double width,
      {bool isCompact = false, bool isLarge = false, bool hasAction = true}) {
    final style = look.components.productCard;
    final photo = switch (style) {
      LookProductCard.framed =>
        (width - _frame * 2) / look.layout.imageAspect + _frame,
      _ => width / look.layout.imageAspect,
    };
    final air = _airOf(style);
    final hasButton =
        hasAction && !isCompact && writesItsAction(look, isLarge: isLarge);

    return (_isATile(look, isLarge: isLarge) ? photo * .74 : photo) +
        air.vertical +
        _wordsHeight(context, isCompact: isCompact, isLarge: isLarge) +
        (_keepsPickerRoom(context, look) && !isCompact
            ? LavkooShadePicker.height
            : 0) +
        (hasButton ? actionHeight + _aboveTheAction : 0);
  }

  static bool _keepsPickerRoom(BuildContext context, LavkooLook look) =>
      _hasPicker(look) && LavkooLevelCards.haveShades(context);

  /// Between the edge of a framed card and its photograph.
  static const double _frame = 8;

  static EdgeInsets _airOf(LookProductCard style) => switch (style) {
        LookProductCard.minimal => const EdgeInsets.fromLTRB(4, 10, 4, 4),
        _ => const EdgeInsets.fromLTRB(12, 8, 12, 12),
      };

  /// Every line a card may have is always given its room, so the prices and the buttons of a row
  /// stand level whatever each product has. The room a product does not use lies above its price.
  static double _wordsHeight(BuildContext context,
      {required bool isCompact, required bool isLarge}) {
    final scaler = MediaQuery.textScalerOf(context);
    final share = isLarge ? _large : 1.0;
    return scaler.scale(_metaSize) * _line +
        2 +
        scaler.scale(_nameSize * share) * _line * 2 +
        4 +
        (isCompact ? 0 : scaler.scale(_metaSize) * _line) +
        scaler.scale(_priceSize * share) * _line;
  }

  /// How much larger the words of a large card are.
  static const double _large = 1.35;

  @override
  Widget build(BuildContext context) {
    if (isRow) return _row(context);
    if (_isATile(look, isLarge: isLarge)) return _tile(context);
    return switch (look.components.productCard) {
      LookProductCard.signature => _signature(context),
      LookProductCard.minimal => _niche(context),
      LookProductCard.framed => _framed(context),
    };
  }

  Widget _signature(BuildContext context) {
    final outline = RoundOutline(look.cardCorners);
    final garden = look.garden;

    return LavkooPress(
      onTap: onTap,
      outline: outline,
      child: DecoratedBox(
        decoration: PaneDecoration(
          outline: outline,
          fill: LinearGradient(colors: [garden.paneOver, garden.paneOver]),
          lineWidth: 0,
          shade: PaneDecoration.paneShade(look),
          isShadeUnderneath: true,
        ),
        child: LavkooWindow(
          outline: outline,
          isDimmed: false,
          child: _overWords(
            context,
            _photo(context, goesOverInto: garden.paneOver),
          ),
        ),
      ),
    );
  }

  Widget _niche(BuildContext context) => LavkooPress(
        onTap: onTap,
        outline: RoundOutline(look.cardCorners),
        child: _overWords(
          context,
          Stack(fit: StackFit.expand, children: [
            LavkooWindow(
              outline: NicheOutline(foot: look.shape.radiusCard.clamp(0, 24)),
              child: _photo(context, hasCorners: false),
            ),
            ..._corners(context, isArched: true),
          ]),
        ),
      );

  Widget _framed(BuildContext context) {
    final outline = RoundOutline(look.cardCorners);

    return LavkooPress(
      onTap: onTap,
      outline: outline,
      child: DecoratedBox(
        decoration: PaneDecoration.of(look, outline: outline),
        child: _overWords(
          context,
          Padding(
            padding: const EdgeInsets.fromLTRB(_frame, _frame, _frame, 0),
            child: LavkooWindow(
              outline: RoundOutline(look.innerCorners),
              child: _photo(context),
            ),
          ),
        ),
      ),
    );
  }

  /// A photograph and the words under it, as high as they need to be or as they are given.
  Widget _overWords(BuildContext context, Widget picture) => LayoutBuilder(
        builder: (context, box) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (box.hasBoundedHeight)
              Expanded(child: picture)
            else
              AspectRatio(aspectRatio: look.layout.imageAspect, child: picture),
            Padding(
              padding: _airOf(look.components.productCard),
              child: _words(context, isLevel: box.hasBoundedHeight),
            ),
          ],
        ),
      );

  Widget _tile(BuildContext context) => LayoutBuilder(
        builder: (context, box) => SizedBox(
          height: box.hasBoundedHeight
              ? null
              : heightOf(context, look, box.maxWidth, isLarge: true),
          child: LavkooPhotoTile(
            onTap: onTap,
            photo: _photo(context, hasCorners: false),
            atStart: _marks(context),
            atEnd: Padding(
                padding: const EdgeInsets.all(_corner + 4), child: heart),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            words: Builder(
              builder: (context) => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_metaLine(context) case final line?) ...[
                    line,
                    const SizedBox(height: 2),
                  ],
                  _nameOf(context, _nameSize * _large),
                  if (shadePicker case final picker?)
                    SizedBox(height: LavkooShadePicker.height, child: picker)
                  else
                    const SizedBox(height: 4),
                  LavkooPrice(price,
                      former: oldPrice, size: _priceSize * _large),
                  if (sellers case final sellers?)
                    _sellers(context, sellers),
                  if (action case final action?) ...[
                    const SizedBox(height: _aboveTheAction),
                    SizedBox(
                        height: actionHeight,
                        width: double.infinity,
                        child: action),
                  ],
                ],
              ),
            ),
          ),
        ),
      );

  Widget _row(BuildContext context) => LavkooPane(
        onTap: onTap,
        padding: const EdgeInsets.all(10),
        child: Row(children: [
          LavkooNiche(
            width: 92,
            height: 114,
            child: _photo(context, hasCorners: false),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_metaLine(context, mayBreak: true) case final line?) ...[
                  line,
                  const SizedBox(height: 2),
                ],
                _nameOf(context, _nameSize + .5),
                const SizedBox(height: 6),
                LavkooPrice(price,
                    former: oldPrice, saving: saving, size: _priceSize),
                if (sellers case final sellers?)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: _sellers(context, sellers),
                  ),
                if (isSoldOut)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: _soldOut(context),
                  ),
                if (shadePicker != null) shadePicker!,
              ],
            ),
          ),
          Column(children: [heart, if (action != null) action!]),
        ]),
      );

  /// The lines of a card from top to bottom, with what is not there left out above the price.
  Widget _words(BuildContext context, {required bool isLevel}) {
    final size = isLarge ? _large : 1.0;
    final hasButton = !isCompact && writesItsAction(look, isLarge: isLarge);
    final picker = isCompact ? null : shadePicker;
    final keepsPickerRoom = picker != null ||
        !isCompact && isLevel && _keepsPickerRoom(context, look);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height:
              _wordsHeight(context, isCompact: isCompact, isLarge: isLarge) +
                  (keepsPickerRoom ? LavkooShadePicker.height : 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_metaLine(context) case final line?) ...[
                line,
                const SizedBox(height: 2),
              ],
              _nameOf(context, _nameSize * size),
              const Spacer(),
              if (picker != null)
                SizedBox(height: LavkooShadePicker.height, child: picker),
              if (!isCompact && (oldPrice != null || sellers != null))
                Row(children: [
                  if (oldPrice case final former?)
                    Flexible(child: LavkooFormerPrice(former, size: _metaSize)),
                  if (sellers case final sellers?) ...[
                    if (oldPrice != null) const SizedBox(width: 8),
                    Flexible(child: _sellers(context, sellers)),
                  ],
                ]),
              SizedBox(
                height:
                    MediaQuery.textScalerOf(context).scale(_priceSize * size) *
                        _line,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: LavkooMoney(price,
                      size: _priceSize * size, color: look.palette.primary),
                ),
              ),
            ],
          ),
        ),
        if (hasButton && (action != null || keepsActionRoom && isLevel))
          Padding(
            padding: const EdgeInsets.only(top: _aboveTheAction),
            child: SizedBox(height: actionHeight, child: action),
          ),
      ],
    );
  }

  Widget _sellers(BuildContext context, String sellers) => Text(sellers,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: textMedium.copyWith(
          fontSize: _metaSize,
          height: _line,
          color: LavkooLook.of(context).palette.mutedText));

  Widget _nameOf(BuildContext context, double size) => LavkooName(
        isCompact ? name : withoutMaker(name, meta),
        style: textBold.copyWith(
            fontSize: size,
            height: _line,
            color: LavkooLook.of(context).palette.text),
      );

  /// Who makes it and what is thought of it, on one line or, where it [mayBreak], under each other.
  Widget? _metaLine(BuildContext context, {bool mayBreak = false}) {
    final letters = textRegular.copyWith(
        fontSize: _metaSize,
        height: _line,
        color: LavkooLook.of(context).palette.mutedText);
    final maker = meta.isEmpty
        ? null
        : Text(meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: letters,
            strutStyle: exactLines(letters));
    final thought = switch (rating) {
      null => null,
      (final average, final many) => _stars(context, average, many, letters),
    };
    if (maker == null && thought == null) return null;

    if (mayBreak) {
      return Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [if (maker != null) maker, if (thought != null) thought],
      );
    }
    return LayoutBuilder(
      builder: (context, line) => Row(children: [
        if (maker != null) Expanded(child: maker),
        if (thought != null) ...[
          if (maker != null) const SizedBox(width: _besideTheMaker),
          ConstrainedBox(
              constraints: BoxConstraints(
                  maxWidth:
                      line.maxWidth - (maker == null ? 0 : _besideTheMaker)),
              child: thought),
        ],
      ]),
    );
  }

  Widget _stars(BuildContext context, String average, String many,
          TextStyle letters) =>
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _ratingMost),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(children: [
            Icon(Icons.star_rounded,
                size: MediaQuery.textScalerOf(context).scale(15),
                color: LavkooLook.of(context).garden.sand),
            const SizedBox(width: 2),
            Text.rich(
              TextSpan(
                text: average,
                style: letters.copyWith(
                    color: LavkooLook.of(context).palette.text,
                    fontWeight: FontWeight.w700),
                children: [TextSpan(text: ' ($many)', style: letters)],
              ),
              textDirection: TextDirection.ltr,
            ),
          ]),
        ),
      );

  /// The photograph, or the photographs that are swiped, and what lies on it.
  ///
  /// Where it [goesOverInto] the pane it stands on there is no line between the two.
  Widget _photo(BuildContext context,
      {bool hasCorners = true, Color? goesOverInto}) {
    final width = isRow ? null : _drawnWidth(context);

    final photograph = ColoredBox(
      color: look.garden.fill,
      child: LavkooCardPhotos(
        firstAddress: photo,
        more: morePhotos,
        first: KeyedSubtree(
          key: photoKey,
          child: SharedPhoto(
            tag: heroTag,
            child: CustomImageWidget(
              image: photo,
              fit: BoxFit.cover,
              drawnWidth: width ?? 120,
            ),
          ),
        ),
      ),
    );

    return Stack(fit: StackFit.expand, clipBehavior: Clip.none, children: [
      if (goesOverInto case final pane?)
        LavkooGoingOver(into: pane, child: photograph)
      else ...[
        photograph,
        if (look.isDark)
          const IgnorePointer(
              child: ColoredBox(color: LavkooWindow.nightShade)),
      ],
      if (isSoldOut && !isRow) ...[
        IgnorePointer(
          child: ColoredBox(color: look.palette.surface.withValues(alpha: .5)),
        ),
        if (signs == null) Center(child: _soldOut(context)),
      ],
      if (hasCorners) ..._corners(context),
    ]);
  }

  double _drawnWidth(BuildContext context) => isLarge
      ? MediaQuery.sizeOf(context).width
      : MediaQuery.sizeOf(context).width * .62;

  Widget _soldOut(BuildContext context) => LavkooTag(
        getTranslated('out_of_stock', context) ?? '',
        color: look.palette.text,
        ink: look.palette.background,
      );

  /// What lies in the corners of a photograph. An arch has none above: there they stand over it.
  List<Widget> _corners(BuildContext context, {bool isArched = false}) => [
        if (_marks(context) case final marks?)
          PositionedDirectional(
            top: isArched ? -4 : 0,
            start: isArched ? -4 : 0,
            end: _corner + _besideTheHeart,
            child: Align(
                alignment: AlignmentDirectional.topStart,
                heightFactor: 1,
                child: marks),
          ),
        // One colour is no choice, and what is sold out offers none.
        if (shades.length > 1 &&
            !isSoldOut &&
            !_hasPicker(look) &&
            look.components.shades != LookShades.none)
          PositionedDirectional(
            bottom: 12,
            start: 10,
            end: 56,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              heightFactor: 1,
              child: LavkooShades(shades),
            ),
          ),
        PositionedDirectional(
            top: isArched ? -4 : _corner,
            end: isArched ? -4 : _corner,
            child: heart),
        if (action case final action?
            when !isCompact && !writesItsAction(look, isLarge: isLarge))
          PositionedDirectional(
            bottom: _corner,
            start: _corner,
            end: _corner,
            child: Align(
                alignment: AlignmentDirectional.centerEnd,
                heightFactor: 1,
                child: action),
          ),
      ];

  /// The badge, and under it what the shop wrote for the product. Where it wrote something, there
  /// is no room in the middle of the photograph for what matters more than a saving: that nobody
  /// can have it now.
  Widget? _marks(BuildContext context) {
    final saysSoldOut = isSoldOut && !isRow && signs != null;
    final isCut = look.components.badge == LookBadge.corner && !saysSoldOut;
    if (badge == null && signs == null) return null;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: _drawnWidth(context) * .7),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (saysSoldOut || badge != null)
            Padding(
              padding: isCut
                  ? EdgeInsets.zero
                  : const EdgeInsetsDirectional.only(top: 10, start: 10),
              child: saysSoldOut ? _soldOut(context) : _badge(context, badge!),
            ),
          if (signs case final signs?)
            Padding(
              padding: EdgeInsetsDirectional.only(
                  top: badge == null && !saysSoldOut ? 2 : 0, start: 6),
              child: signs,
            ),
        ],
      ),
    );
  }

  Widget _badge(BuildContext context, (String, BadgeRole) badge) {
    final palette = look.palette;
    final (text, role) = badge;
    final corners = switch (look.components.badge) {
      LookBadge.pill => BorderRadius.circular(99),
      LookBadge.soft => BorderRadius.circular(8),
      LookBadge.corner => BorderRadiusDirectional.only(
              bottomEnd: Radius.circular(look.innerCorners.topLeft.x))
          .resolve(Directionality.of(context)),
    };
    if (role == BadgeRole.saving) return LavkooSaving(text, corners: corners);
    final (ground, ink) =
        LavkooSaving.coloursOf(look, palette.primary, ink: palette.onPrimary);
    return LavkooTag(text, color: ground, ink: ink, corners: corners);
  }
}

/// Cards that stand level with each other: each of them keeps the room for what one of them has.
class LavkooLevelCards extends InheritedWidget {
  const LavkooLevelCards(
      {super.key, required this.hasShades, required super.child});

  /// Whether shades can be picked on one of them.
  final bool hasShades;

  /// Where nobody says it, there may be one.
  static bool haveShades(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<LavkooLevelCards>()
          ?.hasShades ??
      true;

  @override
  bool updateShouldNotify(LavkooLevelCards old) => old.hasShades != hasShades;
}

/// The shades of a product as its look tells them: how many there are, or the first of them as dots.
class LavkooShades extends StatelessWidget {
  const LavkooShades(this.shades, {super.key, this.isBare = false, this.ink});

  static const int _mostDots = 4;

  final List<Color?> shades;

  /// Among words rather than on a photograph, where they need no plate to be seen on.
  final bool isBare;
  final Color? ink;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final told = '${getTranslated('shades', context) ?? ''}: ${shades.length}';
    final letters = textMedium.copyWith(
        fontSize: 13, height: 1.35, color: ink ?? palette.text);
    final drawn = shades.nonNulls.take(_mostDots).toList();
    final more = shades.length - drawn.length;

    return Container(
      padding: isBare
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: isBare
          ? null
          : BoxDecoration(
              color: palette.surface.withValues(alpha: .92),
              borderRadius: BorderRadius.circular(99)),
      child: look.components.shades == LookShades.count
          ? Text(told,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: letters)
          : Semantics(
              label: told,
              excludeSemantics: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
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
            ),
    );
  }
}
