import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/shown_product.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/time_left.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_headline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// Where the one thing of the day stands, and its words with it.
enum DealPlace {
  /// Beside its words.
  beside,

  /// Large in an arch that is the whole section, with its words on its foot.
  arch,

  /// Small, on a lit card.
  card,
}

/// The one thing of the day on a stage of its own. The line around its arch is what is left of the day: it is whole in the morning and
/// closes towards midnight.
class DealStage extends StatefulWidget {
  const DealStage({
    super.key,
    required this.product,
    required this.place,
    required this.name,
    required this.endsAt,
    this.eyebrow,
    this.title,
    this.subtitle,
    this.hasButton = true,
  });

  final Product product;
  final DealPlace place;

  /// Names the section, see [ProductPhoto.place].
  final String name;
  final String? eyebrow;

  /// Null where the name of the product is all it is called.
  final String? title;
  final String? subtitle;

  /// Null where the clock is turned off, or the deal has no end.
  final DateTime? endsAt;

  /// Whether it can be put into the bag from here.
  final bool hasButton;

  /// A deal of the day on its way.
  static Widget bones() => const _Bones();

  @override
  State<DealStage> createState() => _DealStageState();
}

class _DealStageState extends State<DealStage> with OrdersFromACard {
  final GlobalKey _photo = GlobalKey();
  String? _shade;

  static const double _air = 20;

  /// What the photograph and the words beside it need together, for letters as they usually are.
  static const double _leastBeside = 225;
  static const double _widestCard = 380;
  static const double _widestArch = 460;

  void _open() => WayToProduct.go(widget.product,
      tag: WayToProduct.tagOf(widget.product, widget.name));

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
        child: SectionPart(
          child: switch (widget.place) {
            DealPlace.beside => _beside(context),
            DealPlace.arch => _arch(context),
            DealPlace.card => _card(context),
          },
        ),
      );

  Widget _beside(BuildContext context) => LavkooStage(
        light: const StageLight(at: .74, floor: .78),
        padding: const EdgeInsets.all(_air),
        child: SectionNight(
          child: LayoutBuilder(builder: (context, room) {
            final width = math.min(room.maxWidth * .44, 300.0);
            if (room.maxWidth / MediaQuery.textScalerOf(context).scale(1) <
                _leastBeside) {
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: SizedBox(width: 200, child: _stands(200))),
                    const SizedBox(height: 18),
                    _words(size: 25),
                    const SizedBox(height: 16),
                    _foot(),
                  ]);
            }

            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: _words(size: 25)),
                    const SizedBox(width: 18),
                    SizedBox(width: width, child: _stands(width)),
                  ]),
                  const SizedBox(height: 16),
                  _foot(),
                ]);
          }),
        ),
      );

  Widget _arch(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _widestArch),
          child: _Day(
            until: widget.endsAt,
            isWide: true,
            child: LavkooStage(
              outline: const NicheOutline(foot: 26),
              light: const StageLight(floor: .6),
              padding: const EdgeInsets.fromLTRB(_air, 34, _air, _air),
              child: SectionNight(
                child: LayoutBuilder(builder: (context, room) {
                  final width = room.maxWidth * .74;

                  return Column(children: [
                    SizedBox(
                      width: width,
                      height: ShownProduct.heightFor(context, width),
                      child: _product(),
                    ),
                    const SizedBox(height: 18),
                    _words(size: 29, isCentred: true),
                    const SizedBox(height: 16),
                    _foot(isCentred: true),
                  ]);
                }),
              ),
            ),
          ),
        ),
      );

  Widget _card(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _widestCard),
          child: LavkooPane(
            kind: PaneKind.lamp,
            outline: const TicketOutline(foot: 84),
            padding: const EdgeInsets.fromLTRB(_air, 22, _air, 16),
            child: Column(children: [
              SizedBox(width: 148, child: _stands(148, isOnLamp: true)),
              const SizedBox(height: 14),
              _words(size: 23, isCentred: true, isOnLamp: true),
              const SizedBox(height: 30),
              _foot(isOnLamp: true),
            ]),
          ),
        ),
      );

  Widget _stands(double width, {bool isOnLamp = false}) => _Day(
        until: widget.endsAt,
        isOnLamp: isOnLamp,
        child: SizedBox(
            height: ShownProduct.heightFor(context, width), child: _product()),
      );

  Widget _product() => ProductPhoto(widget.product,
      photo: _photo,
      place: widget.name,
      picture: ProductShades.photoOf(widget.product, _shade));

  Widget _shades(Color? ink) => ProductShades(widget.product,
      ink: ink,
      picked: _shade,
      onPick: (shade) => setState(() => _shade = shade),
      onMore: () => order(widget.product, photo: _photo, shade: _shade));

  /// What it is called, what it is, its shades, and how long it lasts.
  Widget _words(
          {required double size,
          bool isCentred = false,
          bool isOnLamp = false}) =>
      Builder(builder: (context) {
        final look = LavkooLook.of(context);
        final ink = isOnLamp ? look.garden.lampCardInk : look.palette.text;
        final quiet =
            isOnLamp ? ink.withValues(alpha: .86) : look.garden.secondInk;
        final aligned = isCentred ? TextAlign.center : beginningOf(context);

        Widget line(String text, Color color) => Text(text,
            textAlign: aligned,
            textDirection: directionOf(text),
            style: TextStyle(color: color, fontSize: 14, height: 1.5));

        return Column(
            crossAxisAlignment: isCentred
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              if (widget.eyebrow case final eyebrow?)
                line(eyebrow, isOnLamp ? quiet : look.garden.sandText),
              if (widget.title case final title?)
                Semantics(
                  header: true,
                  child: LavkooHeadline(title,
                      size: size, color: ink, textAlign: aligned),
                ),
              if (widget.subtitle case final subtitle?) line(subtitle, quiet),
              const SizedBox(height: 8),
              WayToProduct(
                widget.product,
                tag: WayToProduct.tagOf(widget.product, widget.name),
                child: ProductWords(widget.product,
                    size: 15,
                    maxLines: 3,
                    isCentred: isCentred,
                    ink: isOnLamp ? ink : null),
              ),
              _shades(isOnLamp ? ink : null),
              if (widget.endsAt case final endsAt?)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: TimeLeft(
                    until: endsAt,
                    isCounting: true,
                    builder: (context, left) => left! <= Duration.zero
                        ? const SizedBox.shrink()
                        : ThemeClock(
                            left: left,
                            label: getTranslated('ends_in', context),
                            ink: ink,
                            quiet: quiet,
                            hasDays: false,
                            size: isCentred
                                ? ThemeClock.small
                                : ThemeClock.smallest),
                  ),
                ),
            ]);
      });

  /// What it costs, and the two ways on: to its page, and into the bag.
  Widget _foot({bool isCentred = false, bool isOnLamp = false}) =>
      Builder(builder: (context) {
        final look = LavkooLook.of(context);
        final ink = look.garden.lampCardInk;
        final toItsPage = LavkooButton(
          look: look,
          label: getTranslated('shop_the_deal', context) ?? '',
          height: 48,
          fontSize: 15,
          color: isOnLamp ? ink : null,
          textColor: isOnLamp ? look.garden.lampCard.colors.first : null,
          air: 20,
          onTap: _open,
        );
        final intoTheBag =
            widget.hasButton && !ProductWidget.isSoldOut(widget.product)
                ? OrderRoundButton(
                    product: widget.product, photo: _photo, shade: _shade)
                : null;

        return Column(
            crossAxisAlignment: isCentred
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.stretch,
            children: [
              ProductPrice(widget.product,
                  size: 29,
                  isCentred: isCentred || isOnLamp,
                  color: isOnLamp ? ink : null),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: toItsPage),
                if (intoTheBag != null) ...[
                  const SizedBox(width: 12),
                  intoTheBag,
                ],
              ]),
            ]);
      });
}

/// What is left of the day, as a line around the arch of [child].
class _Day extends StatelessWidget {
  const _Day(
      {required this.until,
      required this.child,
      this.isWide = false,
      this.isOnLamp = false});

  final DateTime? until;
  final Widget child;

  /// Whether [child] is the whole stage, whose line has more room.
  final bool isWide;
  final bool isOnLamp;

  static const double _off = 7;

  /// The deal ends with the day, which is this long.
  static const Duration _whole = Duration(hours: 24);

  @override
  Widget build(BuildContext context) {
    final off = isWide ? 0.0 : _off;
    final held = Padding(
        padding: EdgeInsets.fromLTRB(off, off, off, isWide ? 0 : 3),
        child: child);
    if (until == null) return held;
    final look = LavkooLook.of(context);
    final motion = LavkooMotion.of(context);

    return TimeLeft(
      until: until,
      isCounting: true,
      builder: (context, left) => TweenAnimationBuilder<double>(
        // It closes by the minute, and once from the whole day as it is first seen.
        tween: Tween(
            begin: 1,
            end: (left!.inMinutes / _whole.inMinutes).clamp(0.0, 1.0)),
        duration: motion.moves(MotionFeature.reveal)
            ? motion.duration * 3
            : Duration.zero,
        curve: motion.curve,
        builder: (context, share, _) => CustomPaint(
          foregroundPainter: _DayPainter(
            share,
            color: isOnLamp
                ? look.garden.lampCardInk
                : look.night.garden.sandBright,
            wide: isWide ? 3.5 : 2.6,
            foot: isWide ? 26 : 16,
            direction: Directionality.of(context),
          ),
          child: held,
        ),
      ),
    );
  }
}

class _DayPainter extends CustomPainter {
  const _DayPainter(this.share,
      {required this.color,
      required this.wide,
      required this.foot,
      required this.direction});

  final double share;
  final Color color;
  final double wide;
  final double foot;
  final TextDirection direction;

  static const double _quiet = .24;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final half = size.width / 2;
    // From the foot at the start of the line, over the arch, down to the other foot.
    final way = Path()
      ..moveTo(0, box.bottom - foot)
      ..lineTo(0, half)
      ..arcToPoint(Offset(size.width, half), radius: Radius.circular(half))
      ..lineTo(size.width, box.bottom - foot);
    final whole = way.computeMetrics().first;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = wide
      ..strokeCap = StrokeCap.round;

    canvas.save();
    if (direction == TextDirection.rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas
      ..drawPath(way, line..color = color.withValues(alpha: _quiet))
      ..drawPath(
          whole.extractPath(0, whole.length * share), line..color = color);
    final end = whole.getTangentForOffset(whole.length * share)?.position;
    if (end != null) canvas.drawCircle(end, wide * 1.7, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DayPainter old) =>
      old.share != share ||
      old.color != color ||
      old.wide != wide ||
      old.direction != direction;
}

class _Bones extends StatelessWidget {
  const _Bones();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
          child: const Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LavkooBone(width: 96, height: 13),
                    SizedBox(height: 14),
                    LavkooBone(width: 150, height: 24),
                    SizedBox(height: 14),
                    LavkooBone(width: 120, height: 13),
                    SizedBox(height: 30),
                    LavkooBone(width: 110, height: 24),
                  ]),
            ),
            SizedBox(width: 18),
            LavkooBone(width: 150, height: 196, outline: NicheOutline()),
          ]),
        ),
      );
}
