import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/around_the_screen.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The products of a page, side by side as many as fit. Only the ones in sight are built.
class LavkooProducts extends StatelessWidget {
  const LavkooProducts({super.key, required this.products, this.card});

  final List<Product> products;

  /// Draws one product another way than the card of the shop.
  final Widget Function(Product product)? card;

  static int columnsOf(BuildContext context) =>
      AroundTheScreen.columnsOf(context) ??
      switch (MediaQuery.sizeOf(context).width) {
        < 560 => 2,
        < 900 => 3,
        _ => 4,
      };

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 11),
        sliver: SliverMasonryGrid.count(
          crossAxisCount: columnsOf(context),
          childCount: products.length,
          itemBuilder: (context, index) =>
              card?.call(products[index]) ??
              ProductWidget(productModel: products[index], productNameLine: 2),
        ),
      );
}

/// A sliver that goes on: what is there, and the next part of it as the reader comes near its end.
class LavkooPager extends StatefulWidget {
  const LavkooPager({
    super.key,
    required this.controller,
    required this.onPaginate,
    required this.totalSize,
    required this.offset,
    required this.sliver,
    this.limit = 10,
  });

  /// What scrolls the page.
  final ScrollController controller;

  /// Asks for a part by its number. An answer of false says that it did not come, and the reader is offered to ask again.
  final Function(int offset) onPaginate;
  final int? totalSize;

  /// The last part that came.
  final int? offset;
  final int? limit;
  final Widget sliver;

  @override
  State<LavkooPager> createState() => _LavkooPagerState();
}

class _LavkooPagerState extends State<LavkooPager> {
  /// How far before the end the next part is asked for.
  static const double _ahead = 420;

  int? _asked;
  bool _isLoading = false;
  bool _hasFailed = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_look);
    _lookAfterFrame();
  }

  void Function(Object list, {required bool isMore})? _tell;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tell = AroundTheScreen.listsOf(context);
    _tell?.call(this, isMore: _hasMore);
  }

  @override
  void didUpdateWidget(LavkooPager old) {
    super.didUpdateWidget(old);
    _tell?.call(this, isMore: _hasMore);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_look);
      widget.controller.addListener(_look);
    }
    // Another list, or the same one from its beginning.
    if ((widget.offset ?? 1) < (_asked ?? 1) && !_isLoading) _asked = null;
    _lookAfterFrame();
  }

  @override
  void dispose() {
    _tell?.call(this, isMore: false);
    widget.controller.removeListener(_look);
    super.dispose();
  }

  bool get _hasMore =>
      widget.totalSize != null &&
      (widget.offset ?? 1) * (widget.limit ?? 10) < widget.totalSize!;

  /// A first part that does not fill the screen gives nothing to scroll, so it is looked at once it is laid out.
  void _lookAfterFrame() {
    if (!_hasMore) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _look();
    });
  }

  void _look() {
    if (!widget.controller.hasClients || _isLoading || _hasFailed) return;
    if (widget.controller.positions.length != 1) return;
    final position = widget.controller.position;
    if (!position.hasContentDimensions || position.extentAfter > _ahead) {
      return;
    }
    _ask();
  }

  Future<void> _ask() async {
    final next = (widget.offset ?? 1) + 1;
    if (!_hasMore || (_asked ?? 1) >= next) return;
    setState(() {
      _asked = next;
      _isLoading = true;
      _hasFailed = false;
    });
    final dynamic outcome = await widget.onPaginate(next);
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _hasFailed = outcome == false;
      if (_hasFailed) _asked = next - 1;
    });
    _lookAfterFrame();
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return SliverMainAxisGroup(slivers: [
      widget.sliver,
      SliverToBoxAdapter(
        child: _hasFailed
            ? Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(children: [
                  Text(getTranslated('failed_to_load_more', context) ?? '',
                      style: textRegular.copyWith(
                          fontSize: 14, color: palette.mutedText)),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: 180,
                    child: CustomButton(
                        isBorder: true,
                        buttonText: getTranslated('retry', context),
                        onTap: () {
                          _hasFailed = false;
                          _ask();
                        }),
                  ),
                ]),
              )
            : _isLoading
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Center(
                        child: LavkooRings(
                            width: 34,
                            label: getTranslated('loading', context))),
                  )
                : const SizedBox.shrink(),
      ),
    ]);
  }
}

/// A row that stays under the header while what it steers scrolls past.
class LavkooPinned extends StatelessWidget {
  const LavkooPinned({super.key, required Widget this.child, this.height = 60})
      : builder = null;

  /// For a part that says something else once the page runs beneath it.
  const LavkooPinned.telling(
      {super.key, required this.builder, this.height = 60})
      : child = null;

  final Widget? child;
  final Widget Function(BuildContext context, bool isOver)? builder;
  final double height;

  @override
  Widget build(BuildContext context) => SliverPersistentHeader(
        pinned: true,
        delegate: _Pinned(
          child: child,
          builder: builder,
          height: MediaQuery.textScalerOf(context).scale(1) > 1.3
              ? height * 1.25
              : height,
        ),
      );
}

class _Pinned extends SliverPersistentHeaderDelegate {
  const _Pinned(
      {required this.child, required this.builder, required this.height});

  final Widget? child;
  final Widget Function(BuildContext context, bool isOver)? builder;
  final double height;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrink, bool overlaps) => Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          // What scrolls beneath it goes out in the ground of the page.
          Positioned.fill(
            top: -LavkooGroundPatch.softness,
            bottom: -LavkooGroundPatch.softness,
            child: LavkooGroundPatch(strength: overlaps ? 1 : 0),
          ),
          child ?? builder!(context, overlaps),
        ],
      );

  @override
  bool shouldRebuild(_Pinned old) =>
      old.child != child || old.builder != builder || old.height != height;
}

/// Products in one row that slides under the finger. The cards are as high as they need to be, with small words and with large ones.
class LavkooRail extends StatelessWidget {
  const LavkooRail(
      {super.key, required this.products, this.card, this.width = 178});

  final List<Product> products;
  final Widget Function(Product product)? card;
  final double width;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final product in products)
            SizedBox(
                width: width,
                child: card?.call(product) ??
                    ProductWidget(productModel: product, productNameLine: 2)),
        ]),
      );
}

/// The word that leads from a heading to all of what it names.
class LavkooAll extends StatelessWidget {
  const LavkooAll({super.key, required this.onTap, this.note});

  final VoidCallback onTap;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
          minimumSize: const Size(48, 48), foregroundColor: palette.primary),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (note case final note?) ...[
          Text(note,
              style:
                  textRegular.copyWith(fontSize: 14, color: palette.mutedText)),
          const SizedBox(width: 10),
        ],
        Text(getTranslated('all', context) ?? '',
            style: textBold.copyWith(fontSize: 14, color: palette.primary)),
        const SizedBox(width: 4),
        Icon(forwardChevron(context), size: 14, color: palette.primary),
      ]),
    );
  }
}
