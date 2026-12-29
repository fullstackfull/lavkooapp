import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_shelf.dart';
import 'package:syriapharmacy/features/compare/controllers/compare_controller.dart';
import 'package:syriapharmacy/features/compare/domain/models/compare_model.dart';
import 'package:syriapharmacy/features/compare/widgets/compared_by.dart';
import 'package:syriapharmacy/features/compare/widgets/compared_product.dart';
import 'package:syriapharmacy/features/compare/widgets/side_by_side.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Two or three products on one counter under one lamp, and under each of them what it is, line by line. Their names stay under the header
/// while the lines go past.
class CompareProductScreen extends StatefulWidget {
  const CompareProductScreen({super.key});

  @override
  State<CompareProductScreen> createState() => _CompareProductScreenState();
}

class _CompareProductScreenState extends State<CompareProductScreen> {
  static const int _most = 3;

  @override
  void initState() {
    super.initState();
    context.read<CompareController>()
      ..getCompareList()
      ..getAttributeList();
  }

  /// Nothing is asked first: what stood there can be put back from where it stood.
  void _empty() {
    LavkooTouch.light();
    context.read<CompareController>().removeAllCompareList();
  }

  @override
  Widget build(BuildContext context) {
    final compare = context.watch<CompareController>();
    final kept = [
      for (final one in compare.compareModel?.compareLists ?? const [])
        if (one.product != null) one as CompareLists
    ].take(_most).toList();
    final products = [for (final one in kept) one.product!];
    final gone = [
      for (final one in compare.takenAway)
        if (one.product != null) one
    ].take(_most - kept.length).toList();

    // There is always a place for one more, until there is no room for it, and never less than two: a thing is compared with another.
    final places =
        math.max(kept.length + gone.length, (kept.length + 1).clamp(2, _most));
    final isOnItsWay = compare.compareModel == null && !compare.hasAnswered;

    return LavkooPage(
      title: getTranslated('compare_list', context)!,
      keepsKeyboardOver: true,
      onRefresh: () async => compare.getCompareList(),
      actions: [
        if (kept.isNotEmpty)
          LavkooRoundButton(
              icon: Icons.delete_sweep_outlined,
              label: getTranslated('clear_all', context)!,
              onTap: _empty),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: SideBySide.outside),
            child: LavkooStage(
              light: const StageLight(floor: .86, spread: 1.1),
              padding: const EdgeInsets.only(top: 26, bottom: 6),
              child: Column(children: [
                Stack(alignment: Alignment.bottomCenter, children: [
                  const LavkooBoard(),
                  Padding(
                    padding: const EdgeInsets.only(bottom: LavkooBoard.top),
                    child: SideBySide(edge: SideBySide.inside, [
                      for (var place = 0; place < places; place++)
                        if (isOnItsWay)
                          const ComparedBones()
                        else if (place < kept.length)
                          CompareCard(
                              key: ValueKey(kept[place].id),
                              product: products[place],
                              onTakeAway: () => compare.takeAway(kept[place]))
                        else if (gone.elementAtOrNull(place - kept.length)
                            case final gone?)
                          PlaceOfOneGone(gone.product!,
                              isComingBack: compare.isPuttingBack,
                              onPutBack: compare.putBack)
                        else
                          const EmptyPlace(),
                    ]),
                  ),
                ]),
                if (kept.isNotEmpty || gone.isNotEmpty)
                  SideBySide(edge: SideBySide.inside, [
                    for (var place = 0; place < places; place++)
                      place < kept.length
                          ? ChooseAnother(insteadOf: kept[place])
                          : place < kept.length + gone.length
                              ? const ChooseAnother()
                              : const SizedBox.shrink(),
                  ]),
              ]),
            ),
          ),
        ),
        if (kept.isEmpty)
          SliverToBoxAdapter(child: isOnItsWay ? null : const _HowItWorks())
        else ...[
          LavkooPinned(
            height: ComparedNames.heightOf(context, places: places),
            child: ComparedNames(products, places: places),
          ),
          SliverToBoxAdapter(
            child: ComparedBy(products,
                places: places, attributes: compare.attributeList ?? const []),
          ),
        ],
      ],
    );
  }
}

/// What the empty places are for.
class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(32, 26, 32, 0),
        child: Text(
          getTranslated('compare_how', context)!,
          textAlign: TextAlign.center,
          style: textRegular.copyWith(
              fontSize: 15,
              height: 1.6,
              color: LavkooLook.of(context).palette.mutedText),
        ),
      );
}
