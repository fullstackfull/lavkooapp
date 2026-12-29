import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/features/restock/domain/models/restock_product_model.dart';
import 'package:syriapharmacy/features/restock/widgets/delete_restock_confirm_bottom_sheet.dart';
import 'package:syriapharmacy/features/restock/widgets/restock_list_item_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What the customer waits for: each product under a glass bell on a board of its own, and out of it once the shop has it again.
class RestockListScreen extends StatefulWidget {
  const RestockListScreen({super.key});

  @override
  State<RestockListScreen> createState() => _RestockListScreenState();
}

class _RestockListScreenState extends State<RestockListScreen> {
  final ScrollController _scrolling = ScrollController();

  @override
  void initState() {
    super.initState();
    if (context.read<AuthController>().isLoggedIn()) {
      context.read<RestockController>().getRestockProductList(1);
    }
  }

  @override
  void dispose() {
    _scrolling.dispose();
    super.dispose();
  }

  void _forgetNothing() {
    final restock = context.read<RestockController>();
    if (restock.restockProductModel?.data?.isEmpty ?? false) {
      restock.emptyReStockData();
    }
  }

  void _askToForgetAll() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const DeleteRestockCustomBottomSheetWidget(),
      );

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthController>().isLoggedIn();
    final restock = context.watch<RestockController>();
    final model = restock.restockProductModel;
    final awaited = [
      for (final one in model?.data ?? const <AwaitedProduct>[])
        if (one.product != null) one,
    ];

    return PopScope(
      canPop: Navigator.of(context).canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _forgetNothing();
      },
      child: LavkooPage(
        title: getTranslated('restock_requests', context)!,
        controller: _scrolling,
        onRefresh: isLoggedIn ? () => restock.getRestockProductList(1) : null,
        actions: [
          if (awaited.length > 1)
            LavkooRoundButton(
                icon: Icons.delete_sweep_outlined,
                label: getTranslated('clear_all', context)!,
                onTap: _askToForgetAll),
        ],
        slivers: [
          if (!isLoggedIn)
            SliverToBoxAdapter(
              child: NotLoggedInWidget(
                  message: getTranslated('sign_in_to_see_awaited', context),
                  fromPage: RouterHelper.restockListScreen),
            )
          else if (model == null && restock.isUnanswered)
            SliverToBoxAdapter(
              child:
                  LavkooAskAgain(onAsk: () => restock.getRestockProductList(1)),
            )
          else if (model == null)
            const SliverToBoxAdapter(child: _Bones())
          else if (awaited.isEmpty)
            const SliverFillRemaining(
                hasScrollBody: false, child: Center(child: _Nothing()))
          else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(getTranslated('awaited_how', context)!,
                    style: textRegular.copyWith(
                        fontSize: 14.5,
                        height: 1.5,
                        color: LavkooLook.of(context).palette.mutedText)),
              ),
            ),
            LavkooPager(
              controller: _scrolling,
              onPaginate: restock.getRestockProductList,
              totalSize: model.totalSize,
              offset: int.tryParse(model.offset ?? ''),
              sliver: SliverPadding(
                padding: const EdgeInsets.only(top: 14),
                sliver: SliverList.builder(
                  itemCount: awaited.length,
                  itemBuilder: (_, at) => RestockListItemWidget(awaited[at],
                      key: ValueKey(awaited[at].id)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// No bell stands here yet, and how one comes to.
class _Nothing extends StatelessWidget {
  const _Nothing();

  @override
  Widget build(BuildContext context) => LavkooEmpty(
        scene: LavkooScene.bell,
        title: getTranslated('no_restock_request', context)!,
        note: getTranslated('no_restock_request_how', context)!.replaceFirst(
            '{button}', getTranslated('request_restock', context)!),
        action: CustomButton(
          buttonText: getTranslated('browse_categories', context),
          onTap: RouterHelper.getCategoryScreenRoute,
        ),
      );
}

class _Bones extends StatelessWidget {
  const _Bones();

  static const int _boards = 3;

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Column(children: [
          for (var board = 0; board < _boards; board++)
            const Padding(
              padding: EdgeInsets.fromLTRB(22, 14, 22, 52),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                LavkooBone(
                    width: 116, height: 143, outline: NicheOutline(foot: 4)),
                SizedBox(width: 20),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LavkooBone(width: 74, height: 12),
                        SizedBox(height: 12),
                        LavkooBone(width: 178, height: 17),
                        SizedBox(height: 12),
                        LavkooBone(width: 128, height: 14),
                        SizedBox(height: 16),
                      ]),
                ),
              ]),
            ),
        ]),
      );
}
