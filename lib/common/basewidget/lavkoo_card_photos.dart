import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';

/// The pictures of a product swiped inside its card, over a thin line that says how far one is, in
/// light and dark so that it is seen on any photo. A
/// picture is fetched when a finger first pulls it in. In a row that is swiped itself the finger
/// belongs to the row, and there is the first picture alone.
class LavkooCardPhotos extends StatefulWidget {
  const LavkooCardPhotos({
    super.key,
    required this.first,
    required this.firstAddress,
    required this.more,
  });

  final Widget first;

  /// Another first picture, as a picked shade brings one, is shown at once.
  final String firstAddress;
  final List<String> more;

  @override
  State<LavkooCardPhotos> createState() => _LavkooCardPhotosState();
}

class _LavkooCardPhotosState extends State<LavkooCardPhotos> {
  final PageController _pages = PageController();

  @override
  void didUpdateWidget(LavkooCardPhotos old) {
    super.didUpdateWidget(old);
    if (old.firstAddress != widget.firstAddress && _pages.hasClients) {
      _pages.jumpToPage(0);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.more.isEmpty ||
        Scrollable.maybeOf(context, axis: Axis.horizontal) != null) {
      return widget.first;
    }
    final count = widget.more.length + 1;

    return Stack(fit: StackFit.expand, children: [
      PageView.builder(
        controller: _pages,
        itemCount: count,
        itemBuilder: (context, index) => index == 0
            ? widget.first
            : ExcludeSemantics(
                child: CustomImageWidget(
                    image: widget.more[index - 1], fit: BoxFit.contain)),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 6,
        child: IgnorePointer(
          child: Center(
            child: Container(
              width: 56,
              height: 3,
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .85),
                  boxShadow: const [
                    BoxShadow(color: Color(0x14000000), spreadRadius: 1)
                  ],
                  borderRadius: BorderRadius.circular(3)),
              child: AnimatedBuilder(
                animation: _pages,
                builder: (context, bar) => Align(
                  alignment: AlignmentDirectional(
                      -1 + 2 * _at / (count - 1), 0),
                  child: bar,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / count,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .72),
                        borderRadius: BorderRadius.circular(3)),
                    child: const SizedBox(height: 3),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ]);
  }

  double get _at =>
      _pages.hasClients && _pages.position.hasContentDimensions
          ? (_pages.page ?? 0).clamp(0, widget.more.length).toDouble()
          : 0;
}
