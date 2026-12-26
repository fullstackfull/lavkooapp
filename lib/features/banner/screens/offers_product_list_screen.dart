import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/features/product/controllers/product_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:provider/provider.dart';

class OfferProductListScreen extends StatefulWidget {
  final bool showBackButton;
  const OfferProductListScreen({super.key, this.showBackButton = true});

  @override
  State<OfferProductListScreen> createState() => _OfferProductListScreenState();
}

class _OfferProductListScreenState extends State<OfferProductListScreen> {
  final ScrollController scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    Provider.of<ProductController>(context, listen: false)
        .getDiscountedProductList(1, false);
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ProductController>();
    final found = controller.discountedProductModel;

    return LavkooPage(
      screen: 'shop-offers',
      title: getTranslated('offers', context) ?? '',
      hasBack: widget.showBackButton,
      controller: scrollController,
      slivers: [
        if (found == null)
          const SliverToBoxAdapter(child: LavkooSkeleton(count: 5, height: 180))
        else if (found.products?.isEmpty ?? true)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: NoInternetOrDataScreenWidget(
                isNoInternet: false,
                message: 'currently_no_offers_available',
                icon: Images.noOffer),
          )
        else
          LavkooPager(
            controller: scrollController,
            onPaginate: (offset) =>
                controller.getDiscountedProductList(offset, false),
            totalSize: found.totalSize,
            offset: found.offset,
            sliver: LavkooProducts(products: found.products!),
          ),
      ],
    );
  }
}
