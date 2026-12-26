import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/basewidget/filter_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_directionality_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/brand/domain/models/brand_model.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/search_product/widgets/price_range_input_field.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/debounce_helper.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/brand/controllers/brand_controller.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/search_product/controllers/search_product_controller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:provider/provider.dart';

class SearchFilterBottomSheet extends StatefulWidget {
  const SearchFilterBottomSheet({super.key});

  @override
  SearchFilterBottomSheetState createState() => SearchFilterBottomSheetState();
}

class SearchFilterBottomSheetState extends State<SearchFilterBottomSheet> {
  RangeValues currentRangeValues = const RangeValues(0, 0);
  IndicatorRangeSliderThumbShape indicatorRangeSliderThumbShape =
      IndicatorRangeSliderThumbShape(start: 0, end: 0);
  final TextEditingController? _minController = TextEditingController();
  final TextEditingController? _maxController = TextEditingController();
  final SearchProductController? searchProductController =
      Provider.of<SearchProductController>(Get.context!, listen: false);

  final _debounce = DebounceHelper(milliseconds: 500);

  @override
  void initState() {
    currentRangeValues = RangeValues(
      Provider.of<SearchProductController>(context, listen: false)
          .minFilterValue,
      Provider.of<SearchProductController>(context, listen: false)
          .maxFilterValue,
    );
    indicatorRangeSliderThumbShape = IndicatorRangeSliderThumbShape(
      start: Provider.of<SearchProductController>(context, listen: false)
          .minFilterValue,
      end: Provider.of<SearchProductController>(context, listen: false)
          .maxFilterValue,
    );

    if (searchProductController?.minPrice != null &&
        searchProductController?.maxPrice != null) {
      _minController!.text = searchProductController!.minPrice.toString();
      _maxController!.text = searchProductController!.maxPrice.toString();
    }

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final searchProvider = context.watch<SearchProductController>();
    final categoryProvider = context.watch<CategoryController>();
    final brandProvider = context.watch<BrandController>();
    final config =
        Provider.of<SplashController>(context, listen: false).configModel;
    final amount = textBold.copyWith(fontSize: 17, color: palette.text);

    return LavkooSheet(
      title: getTranslated('sort_and_filter', context),
      action: Row(children: [
        Expanded(
          child: CustomButton(
              isBorder: true,
              buttonText: getTranslated('clear', context),
              onTap: () {
                searchProvider.setFilterIndex(0);
                searchProvider.setFilterApply(isSorted: false);

                Navigator.of(context).pop();
              }),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: CustomButton(
              buttonText: getTranslated('apply', context),
              onTap: () {
                searchProvider.setFilterApply(isSorted: true);
                List<int> selectedBrandIdsList = [];
                List<int> selectedCategoryIdsList = [];

                for (CategoryModel category
                    in categoryProvider.filteredCategoryList) {
                  if (category.isSelected!) {
                    selectedCategoryIdsList.add(category.id!);
                  }
                }
                for (CategoryModel category
                    in categoryProvider.filteredCategoryList) {
                  if (category.isSelected! && category.subCategories != null) {
                    for (int i = 0; i < category.subCategories!.length; i++) {
                      if (category.subCategories?[i].isSelected ?? false) {
                        selectedCategoryIdsList
                            .add(category.subCategories![i].id!);
                      }
                    }
                  }
                }
                for (BrandModel brand in brandProvider.brandList) {
                  if (brand.checked!) {
                    selectedBrandIdsList.add(brand.id!);
                  }
                }

                String selectedAuthorId =
                    searchProvider.selectedAuthorIds.isNotEmpty
                        ? jsonEncode(searchProvider.selectedAuthorIds)
                        : '[]';
                String selectedPublishingId =
                    searchProvider.publishingHouseIds.isNotEmpty
                        ? jsonEncode(searchProvider.publishingHouseIds)
                        : '[]';

                String selectedCategoryId = selectedCategoryIdsList.isNotEmpty
                    ? jsonEncode(selectedCategoryIdsList)
                    : '[]';
                String selectedBrandId = selectedBrandIdsList.isNotEmpty
                    ? jsonEncode(selectedBrandIdsList)
                    : '[]';
                searchProvider.searchProduct(
                    query: searchProvider.searchController.text.toString(),
                    offset: 1,
                    brandIds: selectedBrandId,
                    categoryIds: selectedCategoryId,
                    authorIds: selectedAuthorId,
                    publishingIds: selectedPublishingId,
                    sort: searchProvider.sortText,
                    priceMin: _minController?.text,
                    priceMax: _maxController?.text);
                Navigator.pop(context);
              }),
        ),
      ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        FilterPart(title: getTranslated('sort', context) ?? '', answers: [
          for (final (index, name) in const <String>[
            'default',
            'latest_products',
            'alphabetically_az',
            'alphabetically_za',
            'low_to_high_price',
            'high_to_low_price',
          ].indexed)
            (
              getTranslated(name, context)!,
              searchProvider.filterIndex == index,
              () => searchProvider.setFilterIndex(index)
            ),
        ]),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(getTranslated('price_range', context) ?? '',
                style: textBold.copyWith(fontSize: 16, color: palette.text)),
            const SizedBox(height: 10),
            Wrap(alignment: WrapAlignment.spaceBetween, children: [
              CustomDirectionalityWidget(
                  child: Text(
                      PriceConverter.convertPrice(
                          context, currentRangeValues.start),
                      style: amount)),
              CustomDirectionalityWidget(
                  child: Text(
                      PriceConverter.convertPrice(
                          context, currentRangeValues.end),
                      style: amount)),
            ]),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: SliderTheme(
                data: Theme.of(context).sliderTheme.copyWith(
                    trackHeight: 5,
                    overlayShape: SliderComponentShape.noOverlay,
                    activeTrackColor: palette.accent,
                    inactiveTrackColor: palette.border,
                    thumbColor: palette.accent,
                    disabledThumbColor: palette.surface,
                    rangeThumbShape: indicatorRangeSliderThumbShape,
                    valueIndicatorColor: palette.primary,
                    valueIndicatorTextStyle:
                        textBold.copyWith(color: palette.onPrimary)),
                child: RangeSlider(
                    values: currentRangeValues,
                    max: config?.productMaxUnitPriceRange ?? 0,
                    min: config?.productMinUnitPriceRange ?? 0,
                    divisions: 1000,
                    labels: RangeLabels(
                        PriceConverter.convertPrice(
                            context, currentRangeValues.start),
                        PriceConverter.convertPrice(
                            context, currentRangeValues.end)),
                    onChanged: (RangeValues values) {
                      indicatorRangeSliderThumbShape.start = values.start;
                      indicatorRangeSliderThumbShape.end = values.end;
                      searchProvider.setFilterValue(values.start, values.end);
                      setState(() {
                        currentRangeValues = values;
                        _minController?.text = values.start.toString();
                        _maxController?.text = values.end.toString();
                      });
                    }),
              ),
            ),
            Row(children: [
              Expanded(
                child: PriceRangeInputField(
                    title: 'min_price',
                    textEditingController: _minController!,
                    hintText: searchProvider.minFilterValue.toString(),
                    onInputChanged: (String val) {
                      double? minPrice = Provider.of<SearchProductController>(
                              context,
                              listen: false)
                          .minFilterValue;
                      double? maxPrice = Provider.of<SearchProductController>(
                              context,
                              listen: false)
                          .maxFilterValue;
                      double? inputMinPrice = double.tryParse(val);

                      if (_maxController?.text != '' &&
                          inputMinPrice != null &&
                          inputMinPrice >
                              double.tryParse(_maxController!.text)!) {
                        _minController?.text = minPrice.toString();
                      } else if (inputMinPrice! > maxPrice) {
                        _minController?.text = '';
                        showCustomSnackBarWidget(
                            getTranslated(
                                'min_price_should_not_grater', context),
                            context,
                            snackBarType: SnackBarType.error);
                      } else {
                        setState(() {
                          currentRangeValues = RangeValues(
                              inputMinPrice, currentRangeValues.end);
                        });
                      }
                    }),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PriceRangeInputField(
                    title: 'max_price',
                    textEditingController: _maxController!,
                    hintText: searchProvider.maxFilterValue.toString(),
                    onInputChanged: (String val) {
                      double? maxPrice =
                          Provider.of<SplashController>(context, listen: false)
                              .configModel
                              ?.productMaxUnitPriceRange;
                      double? inputMaxPrice = double.tryParse(val);

                      if (inputMaxPrice != null &&
                          inputMaxPrice > (maxPrice ?? 0)) {
                        _maxController?.text = maxPrice.toString();
                      } else {
                        _debounce.run(() {
                          if (inputMaxPrice == null) {
                            _maxController!.text = '';
                          } else if ((inputMaxPrice) <
                              currentRangeValues.start) {
                          } else {
                            setState(() => currentRangeValues = RangeValues(
                                currentRangeValues.start, inputMaxPrice));
                          }
                        });
                      }
                    }),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class IndicatorRangeSliderThumbShape extends RangeSliderThumbShape {
  double start;
  double end;

  IndicatorRangeSliderThumbShape({
    this.start = 0,
    this.end = 0,
  });

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(20, 20);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    bool? isDiscrete,
    bool? isEnabled,
    bool? isOnTop,
    TextDirection? textDirection,
    required SliderThemeData sliderTheme,
    Thumb? thumb,
    bool? isPressed,
  }) {
    final Canvas canvas = context.canvas;
    const double radius = 9.0;

    // Circle outline
    final Paint outlinePaint = Paint()
      ..color = sliderTheme.thumbColor!
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    // Circle fill
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = sliderTheme.disabledThumbColor!,
    );

    canvas.drawCircle(center, radius, outlinePaint);

    // Pick which value to show
    final double value = thumb == Thumb.start ? start : end;
  }
}
