import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_photo_tile.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/widgets/identity_networks.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_grows.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A person or a shop as the design its owner chose shows them; a press opens their page.
class IdentityCard extends StatelessWidget {
  const IdentityCard(this.identity, {super.key, this.design, this.onOpen});

  final Identity identity;

  /// In place of the design of [identity], where the page is made for one.
  final IdentityDesign? design;

  /// What happens before the page opens.
  final VoidCallback? onOpen;

  void _open() {
    onOpen?.call();
    RouterHelper.getIdentityRoute(slug: identity.slug, name: identity.name);
  }

  @override
  Widget build(BuildContext context) => switch (design ?? identity.design) {
        IdentityDesign.circularStory => _Story(identity, _open),
        IdentityDesign.storeLogo => _Sign(identity, _open),
        IdentityDesign.fullCover => _Cover(identity, _open, ratio: 3 / 4.4),
        IdentityDesign.luxuryCreator =>
          _Cover(identity, _open, ratio: 1.35, isLarge: true),
        IdentityDesign.featuredCampaign =>
          _Cover(identity, _open, ratio: 1.5, isLarge: true, invites: true),
        IdentityDesign.minimal => _Line(identity, _open),
        IdentityDesign.horizontalCompact =>
          _InPane(onTap: _open, child: _Line(identity, null, photo: 84)),
        IdentityDesign.productShowcase => _WithGoods(identity, _open),
        IdentityDesign.expandable => _Opening(identity, _open),
        IdentityDesign.editorial => _Portrait(identity, _open, isRead: true),
        IdentityDesign.videoProfile ||
        IdentityDesign.influencerPortrait =>
          _Portrait(identity, _open),
      };
}

/// The outline a card's picture has.
PaneOutline identityOutline(BuildContext context, String shape) =>
    switch (shape) {
      'round' => const _Round(),
      'soft' => RoundOutline(LavkooLook.of(context).cardCorners),
      'square' => RoundOutline.all(4),
      'cut' => const RoundOutline(BorderRadiusDirectional.only(
          topStart: Radius.circular(44),
          topEnd: Radius.circular(6),
          bottomStart: Radius.circular(6),
          bottomEnd: Radius.circular(44))),
      _ => const NicheOutline(),
    };

class _Round extends RoundOutline {
  const _Round() : super(const BorderRadius.all(Radius.circular(400)));
}

/// Their picture, or the first letter of their name where there is none.
class IdentityPhoto extends StatelessWidget {
  const IdentityPhoto(this.identity,
      {super.key, this.isScene = false, this.drawnWidth});

  final Identity identity;

  /// Whether the wide picture is wanted before the portrait.
  final bool isScene;
  final double? drawnWidth;

  @override
  Widget build(BuildContext context) {
    final letter = LavkooLetter(identity.initial);
    final picture = isScene ? identity.scene : identity.portrait;

    return picture == null
        ? letter
        : CustomImageWidget(
            image: picture,
            fit: BoxFit.cover,
            drawnWidth: drawnWidth,
            alignment: const Alignment(0, -.4),
            instead: letter);
  }
}

/// Their name, and beside it that this shop knows them.
class IdentityName extends StatelessWidget {
  const IdentityName(this.identity,
      {super.key, this.size = 16, this.isCentred = false, this.lines = 2});

  final Identity identity;
  final double size;
  final bool isCentred;
  final int lines;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Text.rich(
      TextSpan(children: [
        TextSpan(text: identity.name),
        if (identity.isVerified)
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 4),
              child: Icon(Icons.verified_rounded,
                  size: size + 2,
                  color: look.garden.sandText,
                  semanticLabel: getTranslated('known_to_this_shop', context)),
            ),
          ),
      ]),
      maxLines: lines,
      overflow: TextOverflow.ellipsis,
      textAlign: isCentred ? TextAlign.center : beginningOf(context),
      style: tajawalBlack.copyWith(
          fontSize: size, height: 1.35, color: look.palette.text),
    );
  }
}

class _Words extends StatelessWidget {
  const _Words(this.words,
      {this.isCentred = false,
      this.lines = 2,
      this.size = 14,
      this.isBright = false});

  final String words;
  final bool isCentred;
  final int lines;
  final double size;
  final bool isBright;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(words,
          maxLines: lines,
          overflow: TextOverflow.ellipsis,
          textAlign: isCentred ? TextAlign.center : beginningOf(context),
          style: textRegular.copyWith(
              fontSize: size,
              height: 1.45,
              color: isBright ? look.garden.sandText : look.palette.mutedText)),
    );
  }
}

/// How many products are theirs, or null where that is not told.
String? _goodsOf(BuildContext context, Identity identity) =>
    switch (identity.products) {
      final count? when count > 0 => countedWords(context, count, 'items'),
      _ => null,
    };

/// A pane that is as high as the row it stands in.
class _InPane extends StatelessWidget {
  const _InPane(
      {required this.onTap,
      required this.child,
      this.padding = const EdgeInsets.all(12)});

  final VoidCallback onTap;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => LavkooPane(
      onTap: onTap,
      padding: padding,
      child: SizedBox(width: double.infinity, child: child));
}

/// A portrait in the shape of the card, and the name under it. Where they have a film the portrait says so.
class _Portrait extends StatelessWidget {
  const _Portrait(this.identity, this.onTap, {this.isRead = false});

  final Identity identity;
  final VoidCallback onTap;

  /// Whether the words are what counts, as in a magazine.
  final bool isRead;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final isCentred = identity.isCentred;
    final outline = identityOutline(context, identity.shape);
    final hasFilm = identity.video != null ||
        identity.design == IdentityDesign.videoProfile;

    final card = Column(
      crossAxisAlignment:
          isCentred ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: identity.shape == 'round' ? 1 : 4 / 5,
          child: LavkooWindow(
            outline: outline,
            child: Stack(fit: StackFit.expand, children: [
              IdentityPhoto(identity, drawnWidth: 180),
              if (hasFilm)
                PositionedDirectional(
                  bottom: 10,
                  end: 10,
                  child: _FilmMark(color: look.night.garden.sandBright),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        if (identity.typeLabel case final type?)
          _Words(type, isCentred: isCentred, lines: 1, isBright: true),
        IdentityName(identity, size: isRead ? 19 : 16, isCentred: isCentred),
        if (identity.headline case final headline?)
          _Words(headline, isCentred: isCentred, lines: isRead ? 4 : 2),
        if (_goodsOf(context, identity) case final goods? when !isRead)
          _Words(goods, isCentred: isCentred, lines: 1),
        IdentityNetworks.onCard(identity, isCentred: isCentred),
      ],
    );

    return identity.ground == 'none'
        ? LavkooPress(outline: outline, onTap: onTap, child: card)
        : _InPane(onTap: onTap, padding: const EdgeInsets.all(8), child: card);
  }
}

class _FilmMark extends StatelessWidget {
  const _FilmMark({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: LavkooWindow.nightShade.withValues(alpha: .62)),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(Icons.play_arrow_rounded,
              size: 20,
              color: color,
              semanticLabel: getTranslated('video', context)),
        ),
      );
}

/// A round picture in a ring of sand.
class _Story extends StatelessWidget {
  const _Story(this.identity, this.onTap);

  final Identity identity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final garden = LavkooLook.of(context).garden;

    return LavkooPress(
      onTap: onTap,
      outline: RoundOutline.all(24),
      child: Column(children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 104),
          child: AspectRatio(
            aspectRatio: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: garden.sand, width: 2)),
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: LavkooWindow(
                    outline: const _Round(),
                    child: IdentityPhoto(identity, drawnWidth: 104)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        IdentityName(identity, size: 15, isCentred: true),
      ]),
    );
  }
}

/// The sign of a shop on a pane.
class _Sign extends StatelessWidget {
  const _Sign(this.identity, this.onTap);

  final Identity identity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _InPane(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(12, 18, 12, 16),
        child: Column(children: [
          SizedBox.square(
            dimension: 84,
            child: LavkooWindow(
              outline: identityOutline(
                  context, identity.shape == 'arch' ? 'soft' : identity.shape),
              child: IdentityPhoto(identity, drawnWidth: 84),
            ),
          ),
          const SizedBox(height: 12),
          IdentityName(identity, isCentred: true),
          if (identity.headline ?? identity.typeLabel case final words?)
            _Words(words, isCentred: true),
          if (_goodsOf(context, identity) case final goods?)
            _Words(goods, isCentred: true, lines: 1, isBright: true),
          IdentityNetworks.onCard(identity, isCentred: true),
        ]),
      );
}

/// The wide picture to the edge of the card, with the words at its foot.
class _Cover extends StatelessWidget {
  const _Cover(this.identity, this.onTap,
      {required this.ratio, this.isLarge = false, this.invites = false});

  final Identity identity;
  final VoidCallback onTap;
  final double ratio;
  final bool isLarge;
  final bool invites;

  @override
  Widget build(BuildContext context) => AspectRatio(
        // Letters twice as large need more of the picture.
        aspectRatio:
            ratio / MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.6),
        child: LavkooPhotoTile(
          onTap: onTap,
          photo: IdentityPhoto(identity,
              isScene: true, drawnWidth: isLarge ? 340 : 180),
          atStart: identity.video == null
              ? null
              : Padding(
                  padding: const EdgeInsets.all(10),
                  child: _FilmMark(
                      color: LavkooLook.of(context).night.garden.sandBright)),
          words: Builder(
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (identity.typeLabel case final type? when isLarge)
                  _Words(type, lines: 1, isBright: true),
                IdentityName(identity, size: isLarge ? 22 : 17),
                if (identity.headline case final headline?)
                  _Words(headline, lines: isLarge ? 2 : 1),
                if (invites)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(getTranslated('see_what_they_chose', context)!,
                        style: textBold.copyWith(
                            fontSize: 15,
                            color: LavkooLook.of(context).garden.sandText)),
                  ),
              ],
            ),
          ),
        ),
      );
}

/// A small picture and the words beside it, in one line.
class _Line extends StatelessWidget {
  const _Line(this.identity, this.onTap, {this.photo = 60, this.atEnd});

  final Identity identity;

  /// Null where the pane around it is pressed.
  final VoidCallback? onTap;
  final double photo;
  final Widget? atEnd;

  @override
  Widget build(BuildContext context) {
    final line = Row(children: [
      SizedBox.square(
        dimension: photo,
        child: LavkooWindow(
          outline: identityOutline(context, identity.shape),
          child: IdentityPhoto(identity, drawnWidth: photo),
        ),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IdentityName(identity),
            if (identity.says ?? identity.headline ?? identity.typeLabel
                case final words?)
              _Words(words),
            if (_goodsOf(context, identity) case final goods? when photo > 60)
              _Words(goods, lines: 1, isBright: true),
          ],
        ),
      ),
      atEnd ??
          Icon(Icons.arrow_forward_ios_rounded,
              size: 15, color: LavkooLook.of(context).palette.mutedText),
    ]);

    return onTap == null
        ? line
        : LavkooPress(
            onTap: onTap,
            outline: RoundOutline.all(20),
            child: Padding(padding: const EdgeInsets.all(8), child: line));
  }
}

/// Their name, and under it a few of the things they chose.
class _WithGoods extends StatelessWidget {
  const _WithGoods(this.identity, this.onTap);

  final Identity identity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _InPane(
        onTap: onTap,
        child: Column(children: [
          _Line(identity, null),
          if (identity.faces.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(children: [
              for (final (index, face) in identity.faces.take(3).indexed) ...[
                if (index > 0) const SizedBox(width: 8),
                Expanded(child: _Face(face)),
              ],
              // Fewer things are not drawn larger.
              for (var missing = identity.faces.length; missing < 3; missing++)
                const Spacer(),
            ]),
          ],
          IdentityNetworks.onCard(identity),
        ]),
      );
}

class _Face extends StatelessWidget {
  const _Face(this.picture);

  final String picture;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 1,
        child: LavkooWindow(
          outline: RoundOutline.all(14),
          child: CustomImageWidget(
              image: picture, fit: BoxFit.cover, drawnWidth: 104),
        ),
      );
}

/// A line that opens and tells more of them.
class _Opening extends StatefulWidget {
  const _Opening(this.identity, this.onTap);

  final Identity identity;
  final VoidCallback onTap;

  @override
  State<_Opening> createState() => _OpeningState();
}

class _OpeningState extends State<_Opening> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final about = widget.identity.about;

    return _InPane(
      onTap: widget.onTap,
      child: LavkooGrows(
        duration: const Duration(milliseconds: 220),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _Line(
            widget.identity,
            null,
            atEnd: about == null
                ? null
                : IconButton(
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 48),
                    tooltip: getTranslated('about_them', context),
                    isSelected: _isOpen,
                    onPressed: () => setState(() => _isOpen = !_isOpen),
                    icon: Icon(_isOpen
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded),
                  ),
          ),
          if (_isOpen && about != null) ...[
            const SizedBox(height: 8),
            _Words(about, lines: 12, size: 15),
          ],
          IdentityNetworks.onCard(widget.identity),
        ]),
      ),
    );
  }
}
