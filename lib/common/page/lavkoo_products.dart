import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/around_the_screen.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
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
                      child: SizedBox.square(
                        dimension: 26,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.6, color: palette.primary),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
      ),
    ]);
  }
}

/// A row that stays under the header while what it steers scrolls past.
class LavkooPinned extends StatelessWidget {
  const LavkooPinned({super.key, required this.child, this.height = 60});

  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) => SliverPersistentHeader(
        pinned: true,
        delegate: _Pinned(
            child: child,
            height: MediaQuery.textScalerOf(context).scale(1) > 1.3
                ? height * 1.25
                : height,
            look: LavkooLook.of(context)),
      );
}

class _Pinned extends SliverPersistentHeaderDelegate {
  const _Pinned(
      {required this.child, required this.height, required this.look});

  final Widget child;
  final double height;
  final LavkooLook look;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrink, bool overlaps) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: look.palette.background,
          border: Border(
              bottom: BorderSide(
                  color: overlaps
                      ? look.palette.border
                      : look.palette.border.withValues(alpha: 0))),
        ),
        child: SizedBox.expand(child: child),
      );

  @override
  bool shouldRebuild(_Pinned old) =>
      old.child != child || old.height != height || old.look != look;
}

/// A picture with its name under it: a category, a part of one, a brand.
class LavkooTile extends StatelessWidget {
  const LavkooTile(
      {super.key,
      required this.name,
      required this.picture,
      required this.onTap,
      this.note,
      this.isOn = false});

  final String name;
  final Widget picture;
  final String? note;
  final VoidCallback onTap;
  final bool isOn;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Semantics(
      button: true,
      selected: isOn,
      child: InkWell(
        onTap: onTap,
        borderRadius: look.innerCorners,
        child: Column(children: [
          AspectRatio(
            aspectRatio: 1,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isOn ? palette.surfaceAlt : palette.surface,
                borderRadius: look.innerCorners,
                border: Border.all(
                    color: isOn ? palette.primary : palette.border,
                    width: isOn ? 1.6 : 1),
              ),
              child: ClipRRect(
                  borderRadius: BorderRadius.circular(8), child: picture),
            ),
          ),
          const SizedBox(height: 8),
          Text(name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: textBold.copyWith(
                  fontSize: 13, height: 1.35, color: palette.text)),
          if (note != null)
            Text(note!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: textRegular.copyWith(
                    fontSize: 11.5, height: 1.5, color: palette.mutedText)),
        ]),
      ),
    );
  }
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
      style: TextButton.styleFrom(minimumSize: const Size(48, 44)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(
            [getTranslated('all', context), if (note != null) note].join(' · '),
            style: textBold.copyWith(fontSize: 13.5, color: palette.primary)),
        const SizedBox(width: 4),
        Icon(forwardChevron(context), size: 14, color: palette.primary),
      ]),
    );
  }
}
