import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/time_left.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_headline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// What a deal is called, how long it still lasts and the way into it: the one lit card of its page,
/// with what the deal is about standing over its edge.
class DealPanel extends StatelessWidget {
  const DealPanel({
    super.key,
    required this.title,
    this.button,
    this.onTap,
    this.eyebrow,
    this.subtitle,
    this.endsAt,
    this.hasDays = true,
    this.isCentred = true,
    this.isBeside = false,
    this.photos = const [],
    this.child,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;

  /// Null where the clock is turned off, or the deal has no end.
  final DateTime? endsAt;

  /// Whether the clock counts days. A deal of one day has none.
  final bool hasDays;

  /// Whether [child] stands beside the words where the page is wide enough for both, and not
  /// always under them.
  final bool isBeside;
  final bool isCentred;

  /// The way into the deal. On its own page it has none.
  final String? button;
  final VoidCallback? onTap;

  /// Of the first products of the deal.
  final List<String> photos;

  /// What stands in it with the words.
  final Widget? child;

  static List<String> photosOf(List<Product> products) => [
        for (final product in products.take(3))
          if (product.thumbnailFullUrl?.path case final String photo) photo,
      ];

  static const double _roomForBoth = 600;
  static const double _air = 20;

  /// How far what the deal is about stands over the card.
  static const double _over = 38;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final isBeside = this.isBeside &&
        child != null &&
        MediaQuery.sizeOf(context).width >= _roomForBoth;
    final isCentred = this.isCentred && !isBeside;
    final hasPhotos = photos.isNotEmpty;
    final words = _words(context, look, isCentred: isCentred);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: SectionPart(
        child: Stack(children: [
          Padding(
            padding: EdgeInsets.only(top: hasPhotos ? _over : 0),
            child: LavkooPane(
              kind: PaneKind.lamp,
              outline: RoundOutline(look.stageCorners),
              onTap: onTap,
              padding: EdgeInsets.fromLTRB(
                  _air,
                  hasPhotos && isCentred
                      ? _Photos.size.height - _over + 14
                      : _air + 2,
                  _air,
                  _air),
              child: SizedBox(
                width: double.infinity,
                child: isBeside
                    ? Row(children: [
                        Expanded(child: words),
                        const SizedBox(width: 24),
                        Flexible(child: child!),
                      ])
                    : Column(children: [
                        words,
                        if (child case final child?)
                          Padding(
                              padding: const EdgeInsets.only(top: 18),
                              child: child),
                      ]),
              ),
            ),
          ),
          if (hasPhotos)
            PositionedDirectional(
              top: 0,
              start: isCentred ? 0 : null,
              end: isCentred ? 0 : _air - 4,
              child: Center(child: _Photos(photos)),
            ),
        ]),
      ),
    );
  }

  Widget _words(BuildContext context, LavkooLook look,
      {required bool isCentred}) {
    final ink = look.garden.lampCardInk;
    final aligned = isCentred ? TextAlign.center : TextAlign.start;
    // Beside what stands at the end of the card there is less room.
    final besidePhotos = photos.isEmpty || isCentred
        ? EdgeInsets.zero
        : EdgeInsetsDirectional.only(end: _Photos.size.width + 4);

    Widget line(String text) => Text(text,
        textAlign: aligned,
        textDirection: directionOf(text),
        style: TextStyle(
            color: ink.withValues(alpha: .86), fontSize: 14, height: 1.5));

    return Column(
      crossAxisAlignment:
          isCentred ? CrossAxisAlignment.center : CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: besidePhotos,
          child: Column(
            crossAxisAlignment: isCentred
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              if (eyebrow case final eyebrow?) line(eyebrow),
              Semantics(
                header: true,
                child: LavkooHeadline(title,
                    size: 27, color: ink, textAlign: aligned),
              ),
              if (subtitle case final subtitle?)
                Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: line(subtitle)),
            ],
          ),
        ),
        if (endsAt != null)
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: TimeLeft(
              until: endsAt,
              isCounting: true,
              builder: (context, left) => left! <= Duration.zero
                  ? const SizedBox.shrink()
                  : ThemeClock(
                      left: left,
                      label: getTranslated('ends_in', context),
                      ink: ink,
                      quiet: ink.withValues(alpha: .86),
                      hasDays: hasDays,
                      size: ThemeClock.small,
                    ),
            ),
          ),
        if (button case final button?)
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: _button(button, look, ink),
          ),
      ],
    );
  }

  Widget _button(String button, LavkooLook look, Color ink) => IntrinsicWidth(
        child: LavkooButton(
          look: look,
          label: button,
          height: 52,
          fontSize: 16,
          color: ink,
          textColor: look.garden.lampCard.colors.first,
          air: 30,
          onTap: onTap,
        ),
      );
}

/// Up to three photographs in niches, leaning on each other.
class _Photos extends StatelessWidget {
  const _Photos(this.photos);

  final List<String> photos;

  static const Size size = Size(142, 104);
  static const Size _niche = Size(74, 92);
  static const double _lean = .12;

  @override
  Widget build(BuildContext context) {
    final shown = photos.take(3).toList();

    // They are of what stands under the card as well, and are told there.
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: size,
        child: Stack(alignment: Alignment.bottomCenter, children: [
          // The first stands in front, and is drawn last.
          for (final (place, photo) in shown.indexed.toList().reversed)
            if (place == 0)
              _standing(photo)
            else
              Positioned(
                bottom: 0,
                left: place == 1 ? 0 : null,
                right: place == 2 ? 0 : null,
                child: Transform.rotate(
                  angle: (place == 1 ? -1 : 1) * _lean * math.pi / 2,
                  child: Transform.scale(scale: .86, child: _standing(photo)),
                ),
              ),
        ]),
      ),
    );
  }

  Widget _standing(String photo) => Builder(builder: (context) {
        final look = LavkooLook.of(context);
        return DecoratedBox(
          decoration: PaneDecoration(
            outline: const NicheOutline(),
            fill: LinearGradient(colors: [
              look.garden.lampCard.colors.first,
              look.garden.lampCard.colors.first,
            ]),
            lineWidth: 0,
            shade: PaneDecoration.paneShade(look),
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: LavkooNiche(
              width: _niche.width,
              height: _niche.height,
              child: CustomImageWidget(
                image: photo,
                fit: BoxFit.cover,
                drawnWidth: _niche.width,
                meanwhile:
                    const LavkooBone(outline: RoundOutline(BorderRadius.zero)),
              ),
            ),
          ),
        );
      });
}
