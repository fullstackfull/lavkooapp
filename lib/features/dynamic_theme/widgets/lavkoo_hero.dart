import 'dart:math' as math;

import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/banner_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/picture_framing.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_carousel_dots.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/held_by_hand.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/while_in_sight.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_headline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_emerging.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_lead.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';

/// The hero of a signature home page.
///
/// The photos slide; the words stand still and change as the photo does. On a stage they stand on
/// the ground the photo goes out in, in the wider arrangements on the photo itself.
class LavkooHero extends StatefulWidget {
  const LavkooHero({
    super.key,
    required this.look,
    required this.section,
    required this.isTappable,
    required this.onTap,
  });

  final LavkooLook look;

  /// A hero, or a banner that stands at the head of the page as one.
  final ThemeSectionSchema section;
  final bool Function(ThemeCard card) isTappable;
  final void Function(ThemeCard card) onTap;

  @override
  State<LavkooHero> createState() => _LavkooHeroState();
}

/// The arrangements a section may choose for its hero; the first three are a theme's own too.
enum HeroStyle {
  stage,
  editorial,
  immersive,
  split,
  centered,
  glass,
  fullscreen;

  static HeroStyle of(ThemeSectionSchema section, LavkooLook look) {
    final style = values
            .where(
                (style) => style.name == section.settings.string('hero_style'))
            .firstOrNull ??
        switch (look.components.hero) {
          LookHero.stage => stage,
          LookHero.editorial => editorial,
          LookHero.immersive => immersive,
        };
    // A drawn stage is night to its foot, and its words stand on it.
    return style == stage && section.cards!.every((card) => card.frames.isEmpty)
        ? immersive
        : style;
  }
}

class _LavkooHeroState extends State<LavkooHero> {
  static const double _mostOfTheScreen = .78;

  /// How far down the screen a picture that leads the page reaches at most, with all that lies on
  /// it: under it something of the shop is seen before anybody scrolls.
  static const double _mostOfALead = .65;

  int _slide = 0;

  @override
  Widget build(BuildContext context) => HeldByHand(
        goesOnByItself: widget.section.settings.flag('autoplay', true) &&
                widget.section.cards!.length > 1 ||
            widget.section.cards!.any((card) => card.frames.length > 1),
        builder: (_) => WhileInSight(builder: _hero),
      );

  Widget _hero(BuildContext context) {
    final look = widget.look;
    final settings = widget.section.settings;
    final cards = widget.section.cards!;
    final card = cards[_slide.clamp(0, cards.length - 1)];
    final kind = HeroStyle.of(widget.section, look);
    final motion = LavkooMotion.of(context);
    final screen = MediaQuery.sizeOf(context);
    final lead = LavkooLead.of(context);

    final isImmersive = kind == HeroStyle.immersive;
    final isFullscreen = kind == HeroStyle.fullscreen;
    final asked =
        settings.integer('height_mobile', settings.integer('height', 560));
    final share = switch (kind) {
      _ when widget.section.type != 'hero_banner' => .86,
      HeroStyle.stage || HeroStyle.centered || HeroStyle.glass => 1.12,
      HeroStyle.editorial || HeroStyle.split => .74,
      HeroStyle.immersive || HeroStyle.fullscreen => 1.3,
    };
    // The shop's height is for a wide page: a phone never draws a hero taller, only shorter, and
    // never one that leaves nothing of the page in sight under it.
    final height = isFullscreen
        // It was asked to fill the screen; the rest of it is where the page is seen to go on.
        ? math.max(320.0, screen.height * _mostOfTheScreen)
        : math.min(
            (screen.width * share)
                .clamp(200.0, asked.clamp(200, 640).toDouble()),
            math.max(
                180.0,
                math.min(
                    screen.height * look.layout.heroMost,
                    screen.height * _mostOfALead -
                        (lead?.covered ?? double.negativeInfinity))),
          );
    final corners = isFullscreen
        ? BorderRadius.zero
        : isImmersive
            ? BorderRadius.vertical(
                bottom: Radius.circular(look.shape.radiusCard))
            : look.cardCorners;

    final interval = Duration(
        milliseconds: settings.integer('interval', 5000).clamp(3000, 20000));
    // As high as the place it is given: large words may need more than the photo's own height.
    final photos = LayoutBuilder(
      builder: (context, place) => CarouselSlider.builder(
        itemCount: cards.length,
        itemBuilder: (context, index, _) => _Photo(
          card: cards[index],
          framing: PictureFraming.of(widget.section, cards[index]),
          // The words stand on their own ground where nothing else lies over the photo; only the
          // wide arrangements shade it, as they do on the website.
          hasVeil: isImmersive || isFullscreen || kind == HeroStyle.centered,
          grows: settings.flag(
                  'ken_burns', widget.section.type == 'hero_banner') &&
              !HeldByHand.of(context) &&
              motion.allowsAutoplay &&
              index == _slide,
          time: interval,
          covered: lead?.covered ?? 0,
          header: lead?.behind ?? 0,
        ),
        options: CarouselOptions(
          height: place.hasTightHeight ? place.maxHeight : height,
          viewportFraction: 1,
          // It goes on by itself only while it is being looked at, and never where the phone or the
          // theme stands still.
          autoPlay: motion.allowsAutoplay &&
              TickerMode.valuesOf(context).enabled &&
              !HeldByHand.of(context) &&
              settings.flag('autoplay', true) &&
              cards.length > 1,
          autoPlayInterval: interval,
          autoPlayAnimationDuration: motion.duration * 1.4,
          autoPlayCurve: motion.curve,
          enableInfiniteScroll: cards.length > 1,
          onPageChanged: (index, _) => setState(() => _slide = index),
        ),
      ),
    );

    // Built where they stand, which may be in another light than the page.
    Widget words(
      BuildContext context, {
      required double size,
      EdgeInsetsGeometry padding = EdgeInsets.zero,
      bool isCentred = false,
      bool isInARow = false,
    }) {
      final look = LavkooLook.of(context);
      final second = ThemeButton.second(context, card.settings,
          color: look.palette.text, fontSize: 15);
      final hasWords = card.title != null ||
          card.subtitle != null ||
          card.eyebrow != null ||
          card.buttonText != null ||
          second != null;
      final isMiddle = isCentred || card.settings.string('align') == 'center';

      return Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasWords)
              AnimatedSwitcher(
                duration: motion.duration,
                layoutBuilder: (current, previous) => Stack(
                  alignment: AlignmentDirectional.bottomStart,
                  fit: StackFit.passthrough,
                  children: [...previous, if (current != null) current],
                ),
                child: _Words(
                  key: ValueKey(_slide),
                  card: card,
                  size: size,
                  isCentred: isMiddle,
                  second: second,
                  isInARow: isInARow,
                  onTap:
                      widget.isTappable(card) ? () => widget.onTap(card) : null,
                ),
              ),
            if (cards.length > 1)
              Padding(
                padding: EdgeInsets.only(top: hasWords ? 16 : 0),
                child: Align(
                  alignment: isMiddle
                      ? Alignment.center
                      : AlignmentDirectional.centerStart,
                  child: SizedBox(
                    width: cards.length * 12 + 16,
                    child: ThemeCarouselDots(
                        count: cards.length, activeIndex: _slide),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (kind == HeroStyle.split) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context, 12)),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: PaneDecoration.of(look,
              kind: PaneKind.solid, outline: RoundOutline(corners)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _tappable(card, photos),
              words(context, size: 30, padding: const EdgeInsets.all(20)),
            ],
          ),
        ),
      );
    }

    if (kind == HeroStyle.editorial) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context, 16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _tappable(card, ClipRRect(borderRadius: corners, child: photos)),
            words(context, size: 36, padding: const EdgeInsets.only(top: 18)),
          ],
        ),
      );
    }

    if (kind == HeroStyle.stage) {
      final padding = EdgeInsets.fromLTRB(lead == null ? 20 : 18, 0,
          lead == null ? 20 : 18, lead == null ? 22 : 6 + lead.foot);
      Widget emerging(BuildContext context) => LavkooEmergingPicture(
            height: height,
            behind: lead?.behind ?? 0,
            picture: _tappable(card, photos),
            words: words(context, size: 42, padding: padding),
          );
      if (lead != null) {
        return LavkooLeadingPicture(
            lead: lead,
            picture: const SizedBox.shrink(),
            child: emerging(context));
      }

      return Padding(
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context, 12)),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: PaneDecoration.of(look,
              kind: PaneKind.stage, outline: RoundOutline(corners)),
          child: SectionNight(child: Builder(builder: emerging)),
        ),
      );
    }

    // On a wide page the pane is a card at the side its merchant chose, which is a side of the
    // photo and not of the language: the photo is not mirrored either.
    final isWide = screen.width >= 768;
    Widget placed(Widget pane) => !isWide
        ? pane
        : Align(
            alignment: switch (card.settings.string('align')) {
              _ when kind == HeroStyle.centered || kind == HeroStyle.glass =>
                Alignment.center,
              'center' => Alignment.center,
              'end' => Alignment.centerLeft,
              _ => Alignment.centerRight,
            },
            child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxWidth: kind == HeroStyle.glass ? 860 : 480),
                child: pane),
          );

    final isOnThePhoto = isImmersive || isFullscreen;
    // A drawn stage is night enough by itself, and leaves the words a side of its own.
    final isDrawn = card.frames.isEmpty;
    final onThePhoto = SectionNight(
      child: Builder(
        builder: (context) => placed(words(
          context,
          size: isFullscreen ? 46 : 40,
          padding: EdgeInsets.fromLTRB(20, 20, 20, 26 + (lead?.foot ?? 0)),
        )),
      ),
    );
    if (isOnThePhoto && !isDrawn) {
      return _onThePhoto(
        lead: lead,
        height: height,
        corners: corners,
        shade: look.cardShadow,
        photo: _tappable(card, photos),
        words: onThePhoto,
      );
    }

    final said = isOnThePhoto
        ? Align(
            alignment: AlignmentDirectional.bottomStart,
            heightFactor: 1,
            child: FractionallySizedBox(
              widthFactor: LavkooDrawnStage.isTall(Size(screen.width, height))
                  ? 1
                  : LavkooDrawnStage.wordsBeside,
              child: onThePhoto,
            ),
          )
        : Padding(
            padding: const EdgeInsets.all(12),
            child: placed(LavkooGlass(
              look: look,
              place: GlassPlace.hero,
              corners: look.innerCorners,
              child: words(
                context,
                size: kind == HeroStyle.centered ? 34 : 28,
                padding: const EdgeInsets.all(18),
                isCentred: kind == HeroStyle.centered,
                isInARow: kind == HeroStyle.glass && isWide,
              ),
            )),
          );
    final stage = DecoratedBox(
      decoration:
          BoxDecoration(borderRadius: corners, boxShadow: look.cardShadow),
      child: ClipRRect(borderRadius: corners, child: _tappable(card, photos)),
    );
    final whole = Stack(
      alignment: kind == HeroStyle.centered
          ? Alignment.center
          : Alignment.bottomCenter,
      children: [
        // Large words on a small phone may need more than the photo's height, and get it.
        if (lead == null) Positioned.fill(child: stage),
        SizedBox(height: height),
        ClipRRect(
            borderRadius: corners, clipper: _OpenAbove(corners), child: said),
      ],
    );

    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal:
              lead != null || isOnThePhoto ? 0 : SectionEdge.of(context, 12)),
      child: lead == null
          ? whole
          : LavkooLeadingPicture(lead: lead, picture: stage, child: whole),
    );
  }

  /// A photo from edge to edge that goes out into the night above its words. Where it leads the page
  /// it begins behind the header, and what the page shows before it lies on it.
  Widget _onThePhoto({
    required LavkooLead? lead,
    required double height,
    required BorderRadius corners,
    required List<BoxShadow> shade,
    required Widget photo,
    required Widget words,
  }) {
    final before = lead?.before;
    final whole = Stack(clipBehavior: Clip.none, children: [
      LavkooEmergingPicture(
        height: height +
            (before == null ? 0 : math.max(0, lead!.covered - lead.behind)),
        behind: lead?.behind ?? 0,
        ground: LavkooEmergingPicture.night,
        picture: photo,
        words: words,
      ),
      if (before != null) Positioned(top: 0, left: 0, right: 0, child: before),
    ]);

    return Stack(clipBehavior: Clip.none, children: [
      Positioned.fill(
        top: -(lead?.behind ?? 0),
        child: DecoratedBox(
          decoration: BoxDecoration(
              color: LavkooEmergingPicture.night,
              borderRadius: corners,
              boxShadow: shade),
        ),
      ),
      ClipRRect(
          borderRadius: corners, clipper: _OpenAbove(corners), child: whole),
    ]);
  }

  Widget _tappable(ThemeCard card, Widget child) => !widget.isTappable(card)
      ? child
      : Semantics(
          button: true,
          label: card.title ?? card.subtitle,
          child: GestureDetector(onTap: () => widget.onTap(card), child: child),
        );
}

/// Rounds the foot of what lies over a photo with the photo, and lets its shade run out above it.
class _OpenAbove extends CustomClipper<RRect> {
  const _OpenAbove(this.corners);

  final BorderRadius corners;

  @override
  RRect getClip(Size size) => corners
      .toRRect(Rect.fromLTRB(0, -size.longestSide, size.width, size.height));

  @override
  bool shouldReclip(_OpenAbove old) => old.corners != corners;
}

class _Photo extends StatelessWidget {
  const _Photo({
    required this.card,
    required this.framing,
    required this.hasVeil,
    required this.grows,
    required this.time,
    required this.covered,
    required this.header,
  });

  final ThemeCard card;
  final PictureFraming framing;

  /// How high the header of the page is that lies on it.
  final double header;

  /// How much of its head lies under the header of the page and what follows it.
  final double covered;

  /// Whether the photo is shaded as dark as the merchant moved it from where the builder starts.
  final bool hasVeil;

  /// Whether the photo grows slowly while it is looked at.
  final bool grows;

  /// How long the slide is seen, which its pictures share.
  final Duration time;

  static const int _veilStart = 35;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final frames = card.frames;
    final veil = (card.settings.integer('overlay', _veilStart).clamp(0, 90) -
            _veilStart) /
        100;

    final photo = switch (frames) {
      // Stands still under the words of its merchant, and says nothing of its own.
      [] => BannerStage(
          leadsTo: card.action,
          seed: seedOf('${card.title}${card.subtitle}'),
          under: covered),
      [final only] => framing.turn(
          context,
          CustomImageWidget(
              image: only, fit: framing.fit, alignment: framing.alignment)),
      _ => PictureFrames(
          images: frames,
          time: time ~/ frames.length,
          framing: framing,
        ),
    };
    final framed = Container(
      width: double.infinity,
      color: framing.fit == BoxFit.contain ? look.palette.surfaceAlt : null,
      child: grows
          ? TweenAnimationBuilder<double>(
              tween: Tween(begin: 1, end: 1.08),
              duration: const Duration(seconds: 14),
              curve: Curves.easeOut,
              builder: (context, size, child) =>
                  Transform.scale(scale: size, child: child),
              child: photo,
            )
          : photo,
    );
    final veiled = !hasVeil || veil <= 0
        ? framed
        : DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
                color: LavkooEmergingPicture.night.withValues(alpha: veil)),
            child: framed,
          );
    final shaded = header <= 0 || frames.isEmpty
        ? veiled
        : CustomPaint(
            foregroundPainter: EveningAbove(header: header), child: veiled);

    return card.imageAlt == null
        ? shaded
        : Semantics(image: true, label: card.imageAlt, child: shaded);
  }
}

/// Evening over the head of a photograph. The header of the page lies on it and writes in light, however pale the photograph is.
class EveningAbove extends CustomPainter {
  const EveningAbove({required this.header});

  final double header;

  static const double _atTheTop = .86;

  /// Where the header ends, which is where the photograph shines through it most.
  static const double atItsFoot = .78;

  static const double _goesOut = 84;

  @override
  void paint(Canvas canvas, Size size) {
    const night = LavkooEmergingPicture.night;
    final place = Rect.fromLTWH(0, 0, size.width, header + _goesOut);

    canvas.drawRect(
        place,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              night.withValues(alpha: _atTheTop),
              night.withValues(alpha: atItsFoot),
              night.withValues(alpha: 0),
            ],
            stops: [0, header / place.height, 1],
          ).createShader(place));
  }

  @override
  bool shouldRepaint(EveningAbove old) => old.header != header;
}

class _Words extends StatelessWidget {
  const _Words({
    super.key,
    required this.card,
    required this.size,
    required this.isCentred,
    required this.second,
    required this.isInARow,
    required this.onTap,
  });

  final ThemeCard card;

  /// How large its heavy words may be.
  final double size;
  final bool isCentred;

  /// A quieter way on beside the button, where the merchant gave one.
  final Widget? second;

  /// Whether the button stands beside the words and not under them.
  final bool isInARow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final aligned = isCentred ? TextAlign.center : null;

    final first = card.buttonText == null
        ? null
        : IntrinsicWidth(
            child: LavkooButton(
              look: look,
              label: card.buttonText!,
              onTap: onTap ?? () {},
              height: 52,
              air: 26,
              fontSize: 16,
            ),
          );
    final button = second == null
        ? first
        : Wrap(
            spacing: 14,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: isCentred ? WrapAlignment.center : WrapAlignment.start,
            children: [if (first != null) first, second!],
          );
    final words = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          isCentred ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        if (card.eyebrow case final eyebrow?)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              eyebrow,
              textDirection: directionOf(eyebrow),
              textAlign: aligned,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: look.garden.sandText,
                  fontSize: 14,
                  fontWeight: FontWeight.w700),
            ),
          ),
        if (card.title case final title?)
          LavkooHeadline(title, size: size, textAlign: aligned),
        if (card.subtitle case final subtitle?)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              subtitle,
              textDirection: directionOf(subtitle),
              textAlign: aligned,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: look.garden.secondInk,
                fontSize: 15,
                height: look.typography.lineHeight.clamp(1.2, 1.6),
              ),
            ),
          ),
        if (button != null && !isInARow)
          Padding(padding: const EdgeInsets.only(top: 16), child: button),
      ],
    );

    return button == null || !isInARow
        ? words
        : Row(children: [
            Expanded(child: words),
            const SizedBox(width: 24),
            Flexible(child: button),
          ]);
  }
}
