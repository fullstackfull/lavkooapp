import 'dart:math' as math;

import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/picture_framing.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_button.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_carousel_dots.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_picture.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/held_by_hand.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/while_in_sight.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_glass.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// The hero of a signature home page.
///
/// The photos slide; the words stand still on one pane of glass over them and change as the photo
/// does. One pane for the whole hero, however many slides the shop has.
class LavkooHero extends StatefulWidget {
  const LavkooHero({
    super.key,
    required this.look,
    required this.section,
    required this.isTappable,
    required this.onTap,
  });

  final LavkooLook look;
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

  static HeroStyle of(ThemeSettings settings, LavkooLook look) =>
      values
          .where((style) => style.name == settings.string('hero_style'))
          .firstOrNull ??
      switch (look.components.hero) {
        LookHero.stage => stage,
        LookHero.editorial => editorial,
        LookHero.immersive => immersive,
      };
}

class _LavkooHeroState extends State<LavkooHero> {
  static const double _mostOfTheScreen = .78;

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
    final kind = HeroStyle.of(settings, look);
    final motion = LavkooMotion.of(context);
    final screen = MediaQuery.sizeOf(context);

    final isImmersive = kind == HeroStyle.immersive;
    final isFullscreen = kind == HeroStyle.fullscreen;
    final asked =
        settings.integer('height_mobile', settings.integer('height', 560));
    final share = switch (kind) {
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
            math.max(180.0, screen.height * look.layout.heroMost),
          );
    final corners = isFullscreen
        ? BorderRadius.zero
        : isImmersive
            ? BorderRadius.vertical(
                bottom: Radius.circular(look.shape.radiusCard))
            : look.cardCorners;

    final photos = CarouselSlider.builder(
      itemCount: cards.length,
      itemBuilder: (context, index, _) => _Photo(
        card: cards[index],
        framing: PictureFraming.of(widget.section, cards[index]),
        // The words stand on their own pane where nothing else lies over the photo; only the
        // wide arrangements shade it, as they do on the website.
        hasVeil: isImmersive || isFullscreen || kind == HeroStyle.centered,
        grows: settings.flag('ken_burns', true) &&
            !HeldByHand.of(context) &&
            motion.allowsAutoplay &&
            index == _slide,
        time: Duration(
            milliseconds:
                settings.integer('interval', 5000).clamp(3000, 20000)),
      ),
      options: CarouselOptions(
        height: height,
        viewportFraction: 1,
        // It goes on by itself only while it is being looked at, and never where the phone or the
        // theme stands still.
        autoPlay: motion.allowsAutoplay &&
            TickerMode.valuesOf(context).enabled &&
            !HeldByHand.of(context) &&
            settings.flag('autoplay', true) &&
            cards.length > 1,
        autoPlayInterval: Duration(
          milliseconds: settings.integer('interval', 5000).clamp(3000, 20000),
        ),
        autoPlayAnimationDuration: motion.duration * 1.4,
        autoPlayCurve: motion.curve,
        enableInfiniteScroll: cards.length > 1,
        onPageChanged: (index, _) => setState(() => _slide = index),
      ),
    );

    final second = ThemeButton.second(context, card.settings,
        color: look.palette.text, fontSize: 14);
    final hasWords = card.title != null ||
        card.subtitle != null ||
        card.buttonText != null ||
        second != null;
    final words = AnimatedSwitcher(
      duration: motion.duration,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.bottomStart,
        fit: StackFit.passthrough,
        children: [...previous, if (current != null) current],
      ),
      child: _Words(
        key: ValueKey(_slide),
        look: look,
        card: card,
        isCentred: kind == HeroStyle.centered ||
            kind != HeroStyle.split &&
                kind != HeroStyle.glass &&
                card.settings.string('align') == 'center',
        second: second,
        isInARow: kind == HeroStyle.glass && screen.width >= 768,
        onTap: widget.isTappable(card) ? () => widget.onTap(card) : null,
      ),
    );
    final dots = ThemeCarouselDots(count: cards.length, activeIndex: _slide);

    if (kind == HeroStyle.split) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context, 12)),
        child: ClipRRect(
          borderRadius: corners,
          child: ColoredBox(
            color: look.palette.surfaceAlt,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _tappable(card, photos),
                if (cards.length > 1)
                  Padding(padding: const EdgeInsets.only(top: 12), child: dots),
                if (hasWords)
                  Padding(padding: const EdgeInsets.all(18), child: words),
              ],
            ),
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
            if (cards.length > 1)
              Padding(padding: const EdgeInsets.only(top: 12), child: dots),
            if (hasWords)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: words,
              ),
          ],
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

    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal:
              isImmersive || isFullscreen ? 0 : SectionEdge.of(context, 12)),
      child: DecoratedBox(
        decoration:
            BoxDecoration(borderRadius: corners, boxShadow: look.cardShadow),
        child: ClipRRect(
          borderRadius: corners,
          child: Stack(
            alignment: kind == HeroStyle.centered
                ? Alignment.center
                : Alignment.bottomCenter,
            children: [
              // Large words on a small phone may need more than the photo's height, and get it.
              Positioned.fill(child: _tappable(card, photos)),
              SizedBox(height: height),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (cards.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ThemeCarouselDots(
                          count: cards.length,
                          activeIndex: _slide,
                          onImage: true),
                    ),
                  if (hasWords)
                    placed(LavkooGlass(
                      look: look,
                      place: GlassPlace.hero,
                      corners: look.innerCorners,
                      child: SizedBox(
                        width: double.infinity,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: AnimatedSize(
                            duration: motion.duration,
                            curve: motion.curve,
                            alignment: Alignment.bottomCenter,
                            child: words,
                          ),
                        ),
                      ),
                    )),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tappable(ThemeCard card, Widget child) => !widget.isTappable(card)
      ? child
      : Semantics(
          button: true,
          label: card.title ?? card.subtitle,
          child: GestureDetector(onTap: () => widget.onTap(card), child: child),
        );
}

class _Photo extends StatelessWidget {
  const _Photo({
    required this.card,
    required this.framing,
    required this.hasVeil,
    required this.grows,
    required this.time,
  });

  final ThemeCard card;
  final PictureFraming framing;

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
      [] => DecoratedBox(
          decoration: BoxDecoration(gradient: look.glow(look.palette.primary))),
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
    final shaded = !hasVeil || veil <= 0
        ? framed
        : DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
                color: look.experience.dark.background.withValues(alpha: veil)),
            child: framed,
          );

    return card.imageAlt == null
        ? shaded
        : Semantics(image: true, label: card.imageAlt, child: shaded);
  }
}

class _Words extends StatelessWidget {
  const _Words({
    super.key,
    required this.look,
    required this.card,
    required this.isCentred,
    required this.second,
    required this.isInARow,
    required this.onTap,
  });

  final LavkooLook look;
  final ThemeCard card;
  final bool isCentred;

  /// A quieter way on beside the button, where the merchant gave one.
  final Widget? second;

  /// Whether the button stands beside the words and not under them.
  final bool isInARow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = look.palette;
    final type = look.typography;
    final aligned = isCentred ? TextAlign.center : null;

    final first = card.buttonText == null
        ? null
        : FilledButton(
            onPressed: onTap ?? () {},
            child: Text(card.buttonText!,
                maxLines: 1, overflow: TextOverflow.ellipsis),
          );
    final button = second == null
        ? first
        : Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: isCentred ? WrapAlignment.center : WrapAlignment.start,
            children: [if (first != null) first, second!],
          );
    final words = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          isCentred ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        if (card.eyebrow != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              card.eyebrow!,
              textDirection: directionOf(card.eyebrow!),
              textAlign: aligned,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: palette.mutedText,
                  fontSize: 12,
                  fontWeight: FontWeight.w700),
            ),
          ),
        if (card.title != null)
          Text(
            card.title!,
            textDirection: directionOf(card.title!),
            textAlign: aligned,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.text,
              fontSize: 22,
              height: 1.3,
              fontWeight: type.headingWeight,
            ),
          ),
        if (card.subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              card.subtitle!,
              textDirection: directionOf(card.subtitle!),
              textAlign: aligned,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.text.withValues(alpha: .86),
                fontSize: 13.5,
                height: type.lineHeight,
              ),
            ),
          ),
        if (button != null && !isInARow)
          Padding(padding: const EdgeInsets.only(top: 12), child: button),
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
