import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/paginated_list_view_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_balance.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/features/home/shimmers/transaction_shimmer.dart';
import 'package:syriapharmacy/features/loyaltyPoint/controllers/loyalty_point_controller.dart';
import 'package:syriapharmacy/features/loyaltyPoint/domain/models/loyalty_point_model.dart';
import 'package:syriapharmacy/features/loyaltyPoint/widget/loyalty_filter_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:syriapharmacy/features/loyaltyPoint/widget/loyalty_point_converter_dialogue_widget.dart';
import 'package:syriapharmacy/features/loyaltyPoint/widget/loyalty_point_info_widget.dart';
import 'package:provider/provider.dart';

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
              SliverToBoxAdapter(
                child: LoyaltyPointInfoWidget(
                  onConvert: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => LoyaltyPointConverterDialogueWidget(
                      myPoint: context
                              .read<ProfileController>()
                              .userInfoModel
                              ?.loyaltyPoint ??
                          0,
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: LavkooHeading(
                  getTranslated('point_history', context)!,
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 10, 8),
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
              ),
              SliverToBoxAdapter(
                child: model?.loyaltyPointList == null
                    ? const TransactionShimmer()
                    : model!.loyaltyPointList!.isEmpty
                        ? const NoInternetOrDataScreenWidget(
                            isNoInternet: false,
                            icon: Images.noTransactionIcon,
                            message: 'no_transaction_history',
                          )
                        : PaginatedListView(
                            scrollController: _scroll,
                            onPaginate: (offset) => loyalty.getLoyaltyPointList(
                              context,
                              offset ?? 1,
                              filterBy: model.filterBy,
                              startDate: model.startDate,
                              endDate: model.endDate,
                              transactionTypes: model.transactionTypes,
                            ),
                            totalSize: model.totalSize,
                            offset: model.offset,
                            itemView: LavkooLedger(entries: [
                              for (final one in model.loyaltyPointList!)
                                LavkooEntry(
                                  title: getTranslated(
                                      one.transactionType ?? '', context)!,
                                  amount: _number((one.credit ?? 0) > 0
                                      ? one.credit
                                      : one.debit),
                                  when: DateTime.parse(one.createdAt!),
                                  isIn: (one.credit ?? 0) > 0,
                                ),
                            ]),
                          ),
              ),
            ],
    );
  }

  static String _number(double? points) => points == null
      ? '0'
      : points == points.roundToDouble()
          ? points.toStringAsFixed(0)
          : '$points';
}
