import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

/// What is in an order, standing on a shelf: the first few things, and how many more there are.
class OrderShelf extends StatelessWidget {
  const OrderShelf(
      {super.key, required this.photos, this.height = 68, this.end});

  final List<String> photos;
  final double height;

  /// Hangs over the other end of the shelf.
  final Widget? end;

  static const int most = 3;
  static const double _plank = 4;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final garden = look.garden;
    final more = photos.length - most;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final photo in photos.take(most))
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 7),
              child: LavkooNiche(
                width: height * .82,
                height: height,
                child: CustomImageWidget(
                    image: photo, width: height, height: height),
              ),
            ),
          if (more > 0)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 2, bottom: 10),
              child: Text('+$more',
                  textDirection: TextDirection.ltr,
                  style: look.figure(20, color: garden.secondInk)),
            ),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.bottomEnd,
              child: Padding(
                  padding: const EdgeInsets.only(bottom: 12), child: end),
            ),
          ),
        ]),
        Container(
          height: _plank,
          decoration: BoxDecoration(
            color: garden.strongLine,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Container(
          height: 7,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                look.palette.text.withValues(alpha: .07),
                look.palette.text.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The first two things of the order, one before the other.
class OrderThings extends StatelessWidget {
  const OrderThings(this.photos, {super.key});

  final List<String> photos;

  static const double _width = 54;
  static const double _height = 66;
  static const double _shown = 30;

  @override
  Widget build(BuildContext context) {
    final shown = photos.take(2).toList();
    if (shown.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      width: _width + _shown * (shown.length - 1),
      height: _height,
      child: Stack(children: [
        for (final (index, photo) in shown.indexed.toList().reversed)
          PositionedDirectional(
            end: _shown * index,
            child: LavkooNiche(
              width: _width,
              height: _height,
              child: CustomImageWidget(
                  image: photo, width: _height, height: _height),
            ),
          ),
      ]),
    );
  }
}
