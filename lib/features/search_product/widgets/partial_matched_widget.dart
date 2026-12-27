import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/common/page/search_examples.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';
import 'package:substring_highlight/substring_highlight.dart';

/// Looks for a product by its name, with the names the shop answers while it is written.
class SearchSuggestion extends StatelessWidget {
  final bool fromCompare;
  final int? id;
  const SearchSuggestion({super.key, this.fromCompare = false, this.id});

  void _search(BuildContext context, SearchProductController search) {
    final written = search.searchController.text;
    if (written.trim().isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('enter_somethings', context), context,
          snackBarType: SnackBarType.warning);
      return;
    }
    search.searchFocusNode.unfocus();
    search.saveSearchAddress(written);
    search.searchProduct(query: written, offset: 1);
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final search = context.watch<SearchProductController>();

    return LayoutBuilder(
      builder: (context, room) => Autocomplete<String>(
        // The names the shop answers to what is written now, and not to the letter before it.
        optionsBuilder: (value) => search.namesLike(value.text.trim()),
        optionsViewBuilder: (context, onSelected, options) => Align(
          alignment: AlignmentDirectional.topStart,
          child: Container(
            width: room.maxWidth,
            margin: const EdgeInsets.only(top: 8),
            constraints: const BoxConstraints(maxHeight: 320),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: look.innerCorners,
                border: Border.all(color: palette.border),
                boxShadow: look.softShadow(1.4)),
            child: Material(
              type: MaterialType.transparency,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 6),
                shrinkWrap: true,
                itemCount: options.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, indent: 50, color: palette.border),
                itemBuilder: (context, index) {
                  final option = options.elementAt(index);

                  return InkWell(
                    onTap: () {
                      if (fromCompare) {
                        search.setSelectedProductId(option, id);
                        Navigator.of(context).pop();
                      } else {
                        search.searchProduct(query: option, offset: 1);
                        onSelected(option);
                        search.searchFocusNode.unfocus();
                      }
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        child: Row(children: [
                          Icon(Icons.search_rounded,
                              size: 20, color: palette.mutedText),
                          const SizedBox(width: 14),
                          Expanded(
                            child: SubstringHighlight(
                                text: option,
                                term: search.searchController.text,
                                textStyle: textRegular.copyWith(
                                    fontSize: 15,
                                    height: 1.4,
                                    color: palette.mutedText),
                                textStyleHighlight: textBold.copyWith(
                                    fontSize: 15,
                                    height: 1.4,
                                    color: palette.text)),
                          ),
                        ]),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        fieldViewBuilder: (context, controller, focusNode, _) {
          // Of two searches open over each other the one that is seen is the one that is narrowed.
          if (ModalRoute.isCurrentOf(context) ?? true) {
            search.searchController = controller;
            search.searchFocusNode = focusNode;
          }

          return Hero(
            tag: 'search',
            child: Material(
              type: MaterialType.transparency,
              child: SearchExamples(
                usual: getTranslated('search_product', context)!,
                builder: (context, words) => LavkooSearchField(
                  controller: controller,
                  focusNode: focusNode,
                  hint: words,
                  onClear: () => search.cleanSearchProduct(notify: true),
                  // A place of the comparison is filled from the names under the field, which stay while it has the focus.
                  onSearch: fromCompare
                      ? (_) => focusNode.requestFocus()
                      : (_) => _search(context, search),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
