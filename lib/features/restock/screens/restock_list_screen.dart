import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_leaving.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/features/restock/controllers/restock_controller.dart';
import 'package:syriapharmacy/features/restock/widgets/delete_restock_confirm_bottom_sheet.dart';
import 'package:syriapharmacy/features/restock/widgets/restock_list_item_widget.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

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
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _forget();
      },
      child: LavkooPage(
        title: getTranslated('restock_request', context)!,
        subtitle: asked == null || asked.isEmpty
            ? null
            : countedWords(
                context, restock.restockProductModel?.totalSize ?? 0, 'items'),
        controller: scrollController,
        isEmpty: asked?.isEmpty ?? false,
        onRefresh: () => restock.getRestockProductList(1),
        actions: [
          if (asked?.isNotEmpty ?? false)
            LavkooRoundButton(
                icon: Icons.delete_sweep_outlined,
                label: getTranslated('clear_all', context)!,
                onTap: () => showModalBottomSheet<void>(
                    backgroundColor: Colors.transparent,
                    isScrollControlled: true,
                    context: context,
                    builder: (_) =>
                        const DeleteRestockCustomBottomSheetWidget())),
        ],
        slivers: [
          if (asked == null)
            const SliverToBoxAdapter(child: _AwaitedBones())
          else if (asked.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: LavkooEmpty(
                  scene: LavkooScene.bell,
                  title: getTranslated('no_restock_request', context)!,
                  note: getTranslated('no_restock_note', context)),
            )
          else
            LavkooPager(
              controller: scrollController,
              onPaginate: (offset) async =>
                  await restock.getRestockProductList(offset),
              totalSize: restock.restockProductModel?.totalSize,
              offset: int.tryParse(restock.restockProductModel!.offset!),
              sliver: SliverToBoxAdapter(
                child: LavkooLeaving(
                  members: asked,
                  idOf: (one) => one.id,
                  builder: (context, one, _) =>
                      RestockListItemWidget(awaited: one),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The products before the shop has answered.
class _AwaitedBones extends StatelessWidget {
  const _AwaitedBones();

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Column(children: [
          for (var one = 0; one < 4; one++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(children: [
                const LavkooBone(
                    width: 92, height: 108, outline: NicheOutline()),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(children: [
                    LavkooBone.line(17),
                    const SizedBox(height: 10),
                    LavkooBone.line(17, share: .6),
                    const SizedBox(height: 12),
                    LavkooBone.line(20, share: .4),
                  ]),
                ),
              ]),
            ),
        ]),
      );
}
