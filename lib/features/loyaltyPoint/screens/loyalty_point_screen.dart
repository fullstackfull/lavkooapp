import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/loyaltyPoint/controllers/loyalty_point_controller.dart';
import 'package:syriapharmacy/features/loyaltyPoint/domain/models/loyalty_point_model.dart';
import 'package:syriapharmacy/features/loyaltyPoint/widget/loyalty_filter_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/loyaltyPoint/widget/loyalty_point_converter_dialogue_widget.dart';
import 'package:syriapharmacy/features/loyaltyPoint/widget/loyalty_point_info_widget.dart';
import 'package:syriapharmacy/features/loyaltyPoint/widget/points_diary.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

class LoyaltyPointScreen extends StatefulWidget {
  const LoyaltyPointScreen({super.key});

  @override
  State<LoyaltyPointScreen> createState() => _LoyaltyPointScreenState();
}

class _LoyaltyPointScreenState extends State<LoyaltyPointScreen> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();

    if (context.read<AuthController>().isLoggedIn()) {
      context
          .read<LoyaltyPointController>()
          .getLoyaltyPointList(context, 1, isUpdate: false);
    }
  }

  int _getFilterCount(LoyaltyPointModel? model) {
    if (model == null) return 0;

    final baseFilters = [
      model.filterBy,
      model.startDate,
    ].whereType<Object>().length;

    return baseFilters + (model.transactionTypes?.length ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    final isGuest = !context.read<AuthController>().isLoggedIn();
    final loyalty = context.watch<LoyaltyPointController>();
    final model = loyalty.loyaltyPointModel;

    return LavkooPage(
      screen: 'shop-loyalty',
      title: getTranslated('loyalty_point', context)!,
      controller: _scroll,
      onRefresh: isGuest ? null : () => loyalty.getLoyaltyPointList(context, 1),
      slivers: isGuest
          ? const [
              SliverFillRemaining(
                  hasScrollBody: false,
                  child: NotLoggedInWidget(
                      fromPage: RouterHelper.loyaltyPointScreen)),
            ]
          : [
              SliverList.list(children: [
                LoyaltyPointInfoWidget(onConvert: _openTheConverter),
                const LoyaltyEarnRate(),
                LavkooHeading(
                  getTranslated('point_history', context)!,
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 10, 4),
                  trailing: LavkooRoundButton(
                    icon: Icons.tune_rounded,
                    label: getTranslated('filter', context)!,
                    count: _getFilterCount(model),
                    onTap: model == null
                        ? null
                        : () => showModalBottomSheet(
                              context: context,
                              backgroundColor: Colors.transparent,
                              isScrollControlled: true,
                              builder: (_) =>
                                  const LoyaltyFilterBottomSheetWidget(),
                            ),
                  ),
                ),
              ]),
              _diary(loyalty),
            ],
    );
  }

  Widget _diary(LoyaltyPointController loyalty) {
    final model = loyalty.loyaltyPointModel;
    final entries = model?.loyaltyPointList;

    if (entries?.isNotEmpty ?? false) {
      return LavkooPager(
        controller: _scroll,
        onPaginate: (offset) => loyalty.getLoyaltyPointList(
          context,
          offset,
          filterBy: model.filterBy,
          startDate: model.startDate,
          endDate: model.endDate,
          transactionTypes: model.transactionTypes,
        ),
        totalSize: model!.totalSize,
        offset: model.offset,
        sliver: SliverToBoxAdapter(child: PointsDiary(entries: entries!)),
      );
    }

    return SliverToBoxAdapter(
      child: loyalty.isLedgerMissing
          ? LavkooAskAgain(onAsk: () => loyalty.getLoyaltyPointList(context, 1))
          : entries == null
              ? const PointsDiaryBones()
              : LavkooEmpty(
                  scene: LavkooScene.bottleEmpty,
                  size: 140,
                  title: getTranslated('no_points_yet', context)!),
    );
  }

  void _openTheConverter() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => LoyaltyPointConverterDialogueWidget(
          myPoint:
              context.read<ProfileController>().userInfoModel?.loyaltyPoint ??
                  0,
        ),
      );
}
