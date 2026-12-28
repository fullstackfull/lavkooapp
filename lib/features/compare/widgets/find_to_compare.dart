import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/compare/controllers/compare_controller.dart';
import 'package:syriapharmacy/features/search_product/domain/models/suggested_product.dart';
import 'package:syriapharmacy/features/search_product/widgets/suggested_products.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Finds a product for the comparison: for an empty place, or in place of the one that is kept there under the number [insteadOf].
Future<void> findToCompare(BuildContext context, {int? insteadOf}) async {
  final compare = context.read<CompareController>();
  final found = await showModalBottomSheet<SuggestedProduct>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FindToCompare());
  if (found == null) return;
  insteadOf == null
      ? compare.addCompareList(found.id)
      : compare.replaceCompareList(insteadOf, found.id);
}

/// A field, and the products whose names answer to what is written in it.
class FindToCompare extends StatefulWidget {
  const FindToCompare({super.key});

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
      title: getTranslated('compare_add', context),
      child: ConstrainedBox(
        // It keeps its height while the names under the field come and go.
        constraints:
            BoxConstraints(minHeight: MediaQuery.sizeOf(context).height * .42),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
          if (words.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Text(getTranslated('compare_find', context)!,
                  style: textRegular.copyWith(
                      fontSize: 15,
                      height: 1.6,
                      color: LavkooLook.of(context).palette.mutedText)),
            )
          else
            SuggestedProducts(
              written: words,
              onTake: (product, {photoTag}) => Navigator.pop(context, product),
            ),
        ]),
      ),
    );
  }
}
