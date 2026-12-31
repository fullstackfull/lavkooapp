import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/product_shimmer_widget.dart';
import 'package:syriapharmacy/common/narrowing/narrowed_products.dart';
import 'package:syriapharmacy/common/narrowing/narrowing.dart';
import 'package:syriapharmacy/common/narrowing/narrowing_bar.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The products a page found, under how many there are and the ways to narrow them and to put them in order. Whether they are on their
/// way, are there, are none or cannot be had, the ways stay.
class FoundProducts extends StatelessWidget {
  const FoundProducts({
    super.key,
    required this.found,
    required this.scrolling,
    required this.offer,
    required this.nothing,
    this.onQuestions,
    this.name,
    this.before,
    this.list,
    this.bones,
  });

  final NarrowedProducts found;

  /// What scrolls the page.
  final ScrollController scrolling;
  final NarrowingOffer Function(BuildContext context) offer;

  /// The questions are about to be seen: what the shop has to be asked for them is asked now.
  final VoidCallback? onQuestions;

  /// Stands where the shop has none of what was asked for.
  final Widget nothing;

  /// What the products are of. The page says it above them; it is told here once that has scrolled away.
  final String? name;

  /// Stands between the ways and the first of the products.
  final Widget? before;

  /// Draws the products as slivers, for a page that shows them in a shape of its own.
  final Widget Function(List<Product> products)? list;

  /// What [list] looks like while they are on their way.
  final Widget? bones;

  /// A list without anything in it has nothing to be counted and nothing that could be narrowed.
  bool get _hasNoneAtAll =>
      found.hasCome && found.products.isEmpty && found.narrowing.isNone;

  @override
  Widget build(BuildContext context) => SliverMainAxisGroup(slivers: [
        if (!_hasNoneAtAll)
          LavkooPinned.telling(
            builder: (context, isOver) => Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 16, 0),
              child: Row(children: [
                Expanded(child: _HowMany(found, name: isOver ? name : null)),
                const SizedBox(width: 12),
                NarrowingButton(
                  now: found.narrowing,
                  offer: offer,
                  onQuestions: onQuestions,
                  onAnswer: (answer) => found.askFor(narrowing: answer),
                ),
              ]),
            ),
          ),
        SliverToBoxAdapter(
          child: NarrowedBy(
            now: found.narrowing,
            onChange: (now) => found.askFor(narrowing: now),
          ),
        ),
        if (before case final before?) SliverToBoxAdapter(child: before),
        if (found.isAsking)
          SliverToBoxAdapter(child: bones ?? const ProductShimmer())
        else if (found.isUnanswered)
          SliverToBoxAdapter(child: LavkooAskAgain(onAsk: found.askFor))
        else if (found.products.isEmpty)
          SliverToBoxAdapter(child: nothing)
        else
          LavkooPager(
            controller: scrolling,
            onPaginate: found.goOn,
            totalSize: found.totalSize,
            offset: found.offset,
            limit: found.limit,
            sliver: list?.call(found.products) ??
                LavkooProducts(products: found.products),
          ),
      ]);
}

/// How many there are once that is known, under what they are of where that is given.
class _HowMany extends StatelessWidget {
  const _HowMany(this.found, {required this.name});

  final NarrowedProducts found;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final motion = LavkooMotion.of(context);
    final count =
        found.hasCome ? countedWords(context, found.totalSize, 'items') : '';
    Widget line(String words, TextStyle style) =>
        Text(words, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    final strong =
        textBold.copyWith(fontSize: 16, height: 1.35, color: palette.text);

    // What is read out is the count alone, so that scrolling says nothing.
    return Semantics(
      liveRegion: true,
      label: count,
      excludeSemantics: true,
      child: AnimatedSwitcher(
        duration: motion.duration,
        layoutBuilder: (now, before) => Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [...before, if (now != null) now]),
        child: Column(
          key: ValueKey(name),
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            line(name ?? count, strong),
            if (name != null)
              line(
                  count,
                  textRegular.copyWith(
                      fontSize: 13, height: 1.35, color: palette.mutedText)),
          ],
        ),
      ),
    );
  }
}
