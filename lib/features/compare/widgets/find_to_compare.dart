import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_shelf.dart';
import 'package:syriapharmacy/features/compare/controllers/compare_controller.dart';
import 'package:syriapharmacy/features/compare/domain/models/compare_model.dart';
import 'package:syriapharmacy/features/compare/widgets/lately_seen.dart';
import 'package:syriapharmacy/features/search_product/domain/models/suggested_product.dart';
import 'package:syriapharmacy/features/search_product/widgets/suggested_products.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Finds a product for the comparison: for an empty place, or in place of [insteadOf].
Future<void> findToCompare(BuildContext context,
    {CompareLists? insteadOf}) async {
  final compare = context.read<CompareController>();
  final found = await showModalBottomSheet<SuggestedProduct>(
      // The counter it is asked for from wears the night, the page does not.
      context: Navigator.of(context).context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FindToCompare(insteadOf: insteadOf));
  if (found == null) return;
  // Asked for once more, the shop would take it away.
  if (compare.compIds.contains(found.id)) {
    if (context.mounted) {
      showCustomSnackBarWidget(
          getTranslated('compare_has_it', context), context,
          snackBarType: SnackBarType.warning);
    }
    return;
  }
  insteadOf == null
      ? compare.addCompareList(found.id)
      : compare.replaceCompareList(insteadOf.id!, found.id);
}

/// The counter in small, with the one place that is to be filled under the lamp, and a field for the name of what is to stand there. Before
/// anything is written, what was looked at last lies ready.
class FindToCompare extends StatefulWidget {
  const FindToCompare({super.key, this.insteadOf});

  /// What leaves its place to what is found; null where a place is free.
  final CompareLists? insteadOf;

  @override
  State<FindToCompare> createState() => _FindToCompareState();
}

class _FindToCompareState extends State<FindToCompare> {
  final _written = TextEditingController();

  @override
  void dispose() {
    _written.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = _written.text.trim();

    return LavkooSheet(
      title: getTranslated(
          widget.insteadOf == null ? 'compare_add' : 'choose_another', context),
      child: ConstrainedBox(
        // It keeps its height while the names under the field come and go.
        constraints:
            BoxConstraints(minHeight: MediaQuery.sizeOf(context).height * .42),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _CounterInSmall(
            [
              for (final one in context
                      .read<CompareController>()
                      .compareModel
                      ?.compareLists ??
                  const <CompareLists>[])
                if (one.product != null) one
            ],
            insteadOf: widget.insteadOf,
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: LavkooSearchField(
              controller: _written,
              autofocus: true,
              hint: getTranslated('search_product', context)!,
              onChanged: (_) => setState(() {}),
              onClear: () => setState(() {}),
              onSearch: (_) {},
            ),
          ),
          if (words.isEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Text(getTranslated('compare_find', context)!,
                  style: textRegular.copyWith(
                      fontSize: 15,
                      height: 1.6,
                      color: LavkooLook.of(context).palette.mutedText)),
            ),
            LatelySeen(
              without: context.read<CompareController>().compIds,
              onTake: (product) => Navigator.pop(context, product),
            ),
          ] else
            SuggestedProducts(
              written: words,
              onTake: (product, {photoTag}) => Navigator.pop(context, product),
            ),
        ]),
      ),
    );
  }
}

/// What stands on the counter already, and where the next one will.
class _CounterInSmall extends StatelessWidget {
  const _CounterInSmall(this.kept, {required this.insteadOf});

  final List<CompareLists> kept;
  final CompareLists? insteadOf;

  static const Size _niche = Size(56, 68);
  static const double _leaving = .4;

  @override
  Widget build(BuildContext context) {
    final instead = insteadOf;
    final at = instead == null
        ? kept.length
        : kept.indexWhere((one) => one == instead);
    final places = [
      for (final one in kept) _photo(one, isLeaving: one == instead),
      if (instead == null) const _FreePlace(size: _niche),
    ];

    return LavkooStage(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      light: StageLight(
          at: .5 + (at - (places.length - 1) / 2) * .22,
          floor: .84,
          spread: .3),
      child: Stack(alignment: Alignment.bottomCenter, children: [
        const LavkooBoard(),
        Padding(
          padding: const EdgeInsets.only(bottom: LavkooBoard.top),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final place in places)
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  child: place),
          ]),
        ),
      ]),
    );
  }

  Widget _photo(CompareLists one, {required bool isLeaving}) {
    final niche = LavkooNiche(
      width: _niche.width,
      height: _niche.height,
      child: CustomImageWidget(
          image: one.product?.thumbnailFullUrl?.path ?? '',
          drawnWidth: _niche.width),
    );
    if (!isLeaving) return niche;

    return Stack(alignment: Alignment.center, children: [
      Opacity(opacity: _leaving, child: niche),
      const LavkooRoundPlate(
          size: 30, child: Icon(Icons.swap_horiz_rounded, size: 18)),
    ]);
  }
}

/// The niche that waits for what is looked for.
class _FreePlace extends StatelessWidget {
  const _FreePlace({required this.size});

  final Size size;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return SizedBox.fromSize(
      size: size,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: look.garden.sandBright.withValues(alpha: .16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
                top: Radius.circular(size.width / 2),
                bottom: const Radius.circular(11)),
            side: BorderSide(color: look.garden.sandBright, width: 1.6),
          ),
        ),
        child: Icon(Icons.add_rounded, size: 24, color: look.garden.sandBright),
      ),
    );
  }
}
