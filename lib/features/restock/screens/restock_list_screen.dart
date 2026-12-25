import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/core/animations/app_animations.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/features/restock/widgets/delete_restock_confirm_bottom_sheet.dart';
import 'package:syriapharmacy/features/restock/widgets/restock_list_item_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:provider/provider.dart';

class RestockListScreen extends StatefulWidget {
  const RestockListScreen({super.key});
  @override
  State<RestockListScreen> createState() => _RestockListScreenState();
}

class _RestockListScreenState extends State<RestockListScreen> {
  final ScrollController scrollController = ScrollController();

  @override
  void initState() {
    Provider.of<RestockController>(context, listen: false)
        .getRestockProductList(1);

    super.initState();
  }

  void _forget() {
    final restock = Provider.of<RestockController>(context, listen: false);
    if (restock.restockProductModel?.data?.isEmpty ?? false) {
      restock.emptyReStockData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final restock = context.watch<RestockController>();
    final asked = restock.restockProductModel?.data;

    return PopScope(
      canPop: Navigator.of(context).canPop(),
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) _forget();
      },
      child: LavkooPage(
        title: getTranslated('restock_request', context)!,
        subtitle: asked == null || asked.isEmpty
            ? null
            : '${restock.restockProductModel?.totalSize ?? 0} ${getTranslated('products', context)}',
        controller: scrollController,
        onRefresh: () async => await restock.getRestockProductList(1),
        actions: [
          if (asked?.isNotEmpty ?? false)
            LavkooRoundButton(
                icon: Icons.delete_sweep_outlined,
                label: getTranslated('clear_all', context)!,
                onTap: () async {
                  showModalBottomSheet(
                      backgroundColor: Colors.transparent,
                      context: context,
                      builder: (_) =>
                          const DeleteRestockCustomBottomSheetWidget());
                }),
        ],
        slivers: [
          if (asked == null)
            const SliverToBoxAdapter(
                child: LavkooSkeleton(count: 5, hasPicture: true))
          else if (asked.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: NoInternetOrDataScreenWidget(
                  isNoInternet: false,
                  message: 'product_not_found',
                  icon: Images.noProduct),
            )
          else
            LavkooPager(
              controller: scrollController,
              onPaginate: (offset) async =>
                  await restock.getRestockProductList(offset),
              totalSize: restock.restockProductModel?.totalSize,
              offset: int.tryParse(restock.restockProductModel!.offset!),
              sliver: SliverList.builder(
                itemCount: asked.length,
                itemBuilder: (context, index) {
                  final data = asked[index];
                  final product = data.product;

                  return RestockListItemWidget(
                          product: product,
                          ratting: product?.rating?.isNotEmpty ?? false
                              ? double.parse('${product?.rating?[0].average}')
                              : 0,
                          data: data,
                          index: index)
                      .animateListEntrance(index);
                },
              ),
            ),
        ],
      ),
    );
  }
}
