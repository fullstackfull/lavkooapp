import 'dart:math' as math;

import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/picture_framing.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_carousel_dots.dart';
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

class _LavkooHeroState extends State<LavkooHero> {
  int _slide = 0;

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    final settings = widget.section.settings;
    final cards = widget.section.cards!;
    final card = cards[_slide.clamp(0, cards.length - 1)];
    final kind = look.components.hero;
    final motion = LavkooMotion.of(context);
    final screen = MediaQuery.sizeOf(context);

    final isImmersive = kind == LookHero.immersive;
    final asked =
        settings.integer('height_mobile', settings.integer('height', 560));
    final share = switch (kind) {
      LookHero.stage => 1.12,
      LookHero.editorial => .74,
      LookHero.immersive => 1.3,
    };
    // The shop's height is for a wide page: a phone never draws a hero taller, only shorter, and
    // never one that leaves nothing of the page in sight under it.
    final height = math.min(
      (screen.width * share).clamp(200.0, asked.clamp(200, 640).toDouble()),
      math.max(180.0, screen.height * look.layout.heroMost),
    );
    final corners = isImmersive
        ? BorderRadius.vertical(bottom: Radius.circular(look.shape.radiusCard))
        : look.cardCorners;

    final photos = CarouselSlider.builder(
      itemCount: cards.length,
      itemBuilder: (context, index, _) => _Photo(
        card: cards[index],
        framing: PictureFraming.of(widget.section, cards[index]),
      ),
      options: CarouselOptions(
        height: height,
        viewportFraction: 1,
        // It moves on its own only while it is being looked at, and only if the look still does.
        autoPlay: motion.continuous &&
            TickerMode.valuesOf(context).enabled &&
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

    final hasWords =
        card.title != null || card.subtitle != null || card.buttonText != null;
    final words = AnimatedSwitcher(
      duration: motion.duration,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.bottomStart,
        children: [...previous, if (current != null) current],
      ),
      child: _Words(
        key: ValueKey(_slide),
        look: look,
        card: card,
        onTap: widget.isTappable(card) ? () => widget.onTap(card) : null,
      ),
    );
    final dots = ThemeCarouselDots(count: cards.length, activeIndex: _slide);

    if (kind == LookHero.editorial) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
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

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isImmersive ? 0 : 12),
      child: DecoratedBox(
        decoration:
            BoxDecoration(borderRadius: corners, boxShadow: look.cardShadow),
        child: ClipRRect(
          borderRadius: corners,
          child: Stack(
            alignment: Alignment.bottomCenter,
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
                    LavkooGlass(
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
                    ),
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
  const _Photo({required this.card, required this.framing});

  final ThemeCard card;
  final PictureFraming framing;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.maybeOf(context);
    return Container(
      width: double.infinity,
      color: framing.fit == BoxFit.contain ? look?.palette.surfaceAlt : null,
      child: card.mobileImage == null
          ? DecoratedBox(
              decoration:
                  BoxDecoration(gradient: look?.glow(look.palette.primary)))
          : CustomImageWidget(
              image: card.mobileImage!,
              fit: framing.fit,
              alignment: framing.alignment,
            ),
    );
  }
}

class _Words extends StatelessWidget {
  const _Words({
    super.key,
    required this.look,
    required this.card,
    required this.onTap,
  });

  final LavkooLook look;
  final ThemeCard card;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = look.palette;
    final type = look.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (card.eyebrow != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              card.eyebrow!,
              textDirection: directionOf(card.eyebrow!),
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
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.text.withValues(alpha: .86),
                fontSize: 13.5,
                height: type.lineHeight,
              ),
            ),
          ),
        if (card.buttonText != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: FilledButton(
              onPressed: onTap ?? () {},
              child: Text(card.buttonText!,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
      ],
    );
  }
}
