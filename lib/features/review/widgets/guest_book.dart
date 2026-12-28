import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/features/review/domain/models/review_model.dart';
import 'package:syriapharmacy/features/review/widgets/review_widget.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';

/// What customers wrote, as a book that lies open: its sheets are sewn on the side the lines begin, more of them lie beneath, and the
/// ribbon that marks the place carries the average.
class GuestBook extends StatelessWidget {
  const GuestBook({super.key, required this.reviews, this.given});

  final List<ReviewModel> reviews;

  /// How the stars were given. Null where nothing is known but the reviews themselves.
  final StarsGiven? given;

  /// How much of the sheet the seam takes.
  static const double _seam = 34;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final given = this.given;
    final before = given == null ? 0 : 1;

    return DecoratedSliver(
      decoration: _Sheets(look),
      sliver: SliverPadding(
        padding: const EdgeInsetsDirectional.only(start: _seam, end: 18),
        sliver: SliverList.separated(
          itemCount: before + reviews.length,
          separatorBuilder: (_, __) =>
              Divider(height: 1, color: look.garden.line),
          itemBuilder: (_, at) => at < before
              ? _Opening(given!)
              : ReviewWidget(
                  reviewModel: reviews[at - before], isInABook: true),
        ),
      ),
    );
  }
}

/// How many gave each number of stars, from five down to one, and what it comes to.
@immutable
class StarsGiven {
  const StarsGiven({required this.average, required this.counts});

  final double average;
  final List<int> counts;

  int get all => counts.fold(0, (sum, count) => sum + count);
}

/// The sheets of the book under what is written on them.
class _Sheets extends Decoration {
  const _Sheets(this.look);

  final LavkooLook look;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _SheetsPainter(look);

  @override
  bool operator ==(Object other) => other is _Sheets && other.look == look;

  @override
  int get hashCode => look.hashCode;
}

class _SheetsPainter extends BoxPainter {
  _SheetsPainter(this.look);

  final LavkooLook look;

  static const Radius _corner = Radius.circular(20);
  static const Radius _sewn = Radius.circular(6);
  static const double _thread = 13;
  static const double _stitch = 9;
  static const double _hole = 8;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final box = offset & configuration.size!;
    final isFromTheLeft = configuration.textDirection != TextDirection.rtl;
    final sheet = _sheet(box, isFromTheLeft);

    for (final shade in PaneDecoration.paneShade(look)) {
      canvas.drawRRect(sheet.shift(shade.offset).inflate(shade.spreadRadius),
          shade.toPaint());
    }
    for (final beneath in const [2, 1]) {
      _lay(
          canvas,
          _sheet(
              Rect.fromLTRB(box.left + 5 * beneath, box.bottom - 60,
                  box.right - 5 * beneath, box.bottom + 5 * beneath),
              isFromTheLeft),
          Color.lerp(look.palette.surface,
              look.garden.shade.withValues(alpha: 1), .05 * beneath)!);
    }
    _lay(canvas, sheet, look.palette.surface);
    canvas
      ..save()
      ..clipRRect(sheet);
    _sew(canvas, box, isFromTheLeft);
    canvas.restore();
  }

  RRect _sheet(Rect box, bool isFromTheLeft) => RRect.fromRectAndCorners(box,
      topLeft: isFromTheLeft ? _sewn : _corner,
      bottomLeft: isFromTheLeft ? _sewn : _corner,
      topRight: isFromTheLeft ? _corner : _sewn,
      bottomRight: isFromTheLeft ? _corner : _sewn);

  void _lay(Canvas canvas, RRect sheet, Color paper) => canvas
    ..drawRRect(sheet, Paint()..color = paper)
    ..drawRRect(
        sheet.deflate(.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = look.garden.line);

  /// The fold the sheets go down into and the thread that holds them.
  void _sew(Canvas canvas, Rect box, bool isFromTheLeft) {
    final fold = isFromTheLeft
        ? Rect.fromLTWH(box.left, box.top, GuestBook._seam * .8, box.height)
        : Rect.fromLTWH(box.right - GuestBook._seam * .8, box.top,
            GuestBook._seam * .8, box.height);
    final dark = look.isDark ? .5 : .13;
    canvas.drawRect(
        fold,
        Paint()
          ..shader = LinearGradient(
            begin: isFromTheLeft ? Alignment.centerLeft : Alignment.centerRight,
            end: isFromTheLeft ? Alignment.centerRight : Alignment.centerLeft,
            colors: [
              look.garden.shade.withValues(alpha: dark),
              look.garden.shade.withValues(alpha: 0),
            ],
          ).createShader(fold));

    final thread = Paint()
      ..color = look.garden.sand
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    final seen = canvas.getLocalClipBounds().intersect(box);
    final x = isFromTheLeft ? box.left + _thread : box.right - _thread;
    const step = _stitch + _hole;
    var y = box.top + 18;
    if (seen.top > y) y += ((seen.top - y) / step).floor() * step;
    for (; y < seen.bottom && y + _stitch < box.bottom - 14; y += step) {
      canvas.drawLine(Offset(x, y), Offset(x, y + _stitch), thread);
    }
  }
}

/// What stands on the first page of the book.
class _Opening extends StatelessWidget {
  const _Opening(this.given);

  final StarsGiven given;

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);
    final moves = motion.moves(MotionFeature.page);

    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: moves ? .3 : 1, end: 1),
        duration: moves ? motion.time(MotionFeature.page, 1.6) : Duration.zero,
        curve: Curves.easeOutCubic,
        builder: (context, out, _) =>
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _Marker(given.average, out: out),
          const SizedBox(width: 20),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 22),
              child: _Columns(given, risen: out),
            ),
          ),
        ]),
      ),
    );
  }
}

/// The ribbon that marks the place, let out of the book as far as [out] says.
class _Marker extends StatelessWidget {
  const _Marker(this.average, {required this.out});

  final double average;
  final double out;

  static const Size _size = Size(66, 128);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final night = look.night;
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);

    return ClipRect(
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: out,
        child: CustomPaint(
          painter: _RibbonPainter(look),
          child: SizedBox(
            width: _size.width * scale,
            height: _size.height * scale,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 24, 6, 26),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.star_rounded,
                      size: 24, color: night.garden.sandBright),
                  const SizedBox(height: 4),
                  Text(average.toStringAsFixed(1),
                      style: night
                          .figure(30, color: night.palette.text)
                          .copyWith(height: 1.1)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter(this.look);

  final LavkooLook look;

  static const double _cut = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final night = look.night;
    final cloth = Path()
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width / 2, size.height - _cut)
      ..lineTo(0, size.height)
      ..close();
    canvas
      ..drawShadow(cloth, look.garden.shade.withValues(alpha: 1), 1.5, false)
      ..drawPath(
          cloth,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [night.garden.ground.last, look.experience.light.primary],
            ).createShader(Offset.zero & size))
      ..clipPath(cloth);
    final hem = Paint()
      ..color = night.garden.sand.withValues(alpha: .7)
      ..strokeWidth = 1;
    for (final x in [4.0, size.width - 4]) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), hem);
    }
  }

  @override
  bool shouldRepaint(_RibbonPainter old) => old.look != look;
}

/// How many gave five stars, four, and so on, as columns of a colonnade that has [risen] so far.
class _Columns extends StatelessWidget {
  const _Columns(this.given, {required this.risen});

  final StarsGiven given;
  final double risen;

  static const double _height = 64;
  static const double _least = 5;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (at, count) in given.counts.indexed)
            Expanded(child: _column(LavkooLook.of(context), 5 - at, count)),
        ],
      );

  Widget _column(LavkooLook look, int stars, int count) {
    final share = given.all == 0 ? 0.0 : count / given.all;
    final figure = look
        .figure(15, color: look.palette.text)
        .copyWith(height: 1.2, fontWeight: FontWeight.w500);

    return Semantics(
      label: '$stars: $count',
      excludeSemantics: true,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('$count',
                style: count == 0
                    ? figure.copyWith(color: look.palette.mutedText)
                    : figure)),
        const SizedBox(height: 5),
        Container(
          width: 20,
          height: _least + (_height - _least) * share * risen,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            gradient: count == 0
                ? null
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      look.night.garden.sandBright,
                      look.garden.sand,
                    ],
                  ),
            color: count == 0 ? look.garden.fill : null,
          ),
        ),
        ColoredBox(
          color: look.garden.sand,
          child: const SizedBox(width: double.infinity, height: 1.5),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('$stars',
                style: figure.copyWith(
                    fontSize: 14, color: look.palette.mutedText)),
            const SizedBox(width: 2),
            Icon(Icons.star_rounded, size: 14, color: look.garden.sand),
          ]),
        ),
      ]),
    );
  }
}

/// A photograph somebody took, put into the book as a print, a little askew like every one that is put in by hand.
class PrintInABook extends StatelessWidget {
  const PrintInABook({super.key, required this.at, required this.child});

  /// The place of the print among those beside it.
  final int at;
  final Widget child;

  static const Size size = Size(92, 112);
  static const List<double> _turns = [-.036, .028, -.016, .034, -.026];

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: _turns[at % _turns.length],
        child: Container(
          width: size.width,
          height: size.height,
          padding: const EdgeInsets.fromLTRB(5, 5, 5, 15),
          decoration: BoxDecoration(
            color: LavkooMarkPlate.ivory,
            borderRadius: BorderRadius.circular(3),
            boxShadow: PaneDecoration.paneShade(LavkooLook.of(context)),
          ),
          child: child,
        ),
      );
}
