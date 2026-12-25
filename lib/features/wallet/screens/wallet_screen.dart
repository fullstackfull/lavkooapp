import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:syriapharmacy/common/basewidget/paginated_list_view_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/home/shimmers/transaction_shimmer.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/features/wallet/domain/models/wallet_transaction_model.dart';
import 'package:syriapharmacy/features/wallet/widgets/wallet_ledger.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/wallet/widgets/wallet_bonus_widget.dart';
import 'package:syriapharmacy/features/wallet/widgets/wallet_card_widget.dart';
import 'package:syriapharmacy/features/wallet/widgets/wallet_filter_bottom_sheet_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:provider/provider.dart';

class WalletScreen extends StatefulWidget {
  final bool isBacButtonExist;
  const WalletScreen({super.key, this.isBacButtonExist = true});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final tooltipController = JustTheController();
  final TextEditingController inputAmountController = TextEditingController();
  final FocusNode focusNode = FocusNode();

  final ScrollController scrollController = ScrollController();
  final bool isGuestMode =
  !Provider.of<AuthController>(Get.context!, listen: false).isLoggedIn();

  @override
  void initState() {
    super.initState();

    if (Provider.of<AuthController>(context, listen: false).isLoggedIn()) {
      Provider.of<WalletController>(context, listen: false)
          .getTransactionList(1, isUpdate: false);
      Provider.of<ProfileController>(context, listen: false)
          .getUserInfo(context);
      Provider.of<WalletController>(context, listen: false)
          .getWalletBonusBannerList();
    }
  }

  @override
  void dispose() {
    super.dispose();

    tooltipController.dispose();
    inputAmountController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletController>();
    final model = wallet.walletTransactionModel;

    return LavkooPage(
      screen: 'shop-wallet',
      title: getTranslated('wallet', context)!,
      controller: scrollController,
      onRefresh: () => wallet.getTransactionList(1),
      hasBack: widget.isBacButtonExist,
      keepsKeyboardOver: true,
      slivers: isGuestMode
          ? const [
              SliverFillRemaining(
                  hasScrollBody: false,
                  child:
                      NotLoggedInWidget(fromPage: RouterHelper.walletScreen)),
            ]
          : [
              SliverToBoxAdapter(
                child: WalletCardWidget(
                  tooltipController: tooltipController,
                  focusNode: focusNode,
                  inputAmountController: inputAmountController,
                ),
              ),
              if (context
                      .read<SplashController>()
                      .configModel
                      ?.addFundsToWallet ==
                  1)
                const SliverToBoxAdapter(child: WalletBonusWidget()),
              SliverToBoxAdapter(
                child: LavkooHeading(
                  getTranslated('wallet_history', context)!,
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 10, 8),
                  trailing: LavkooRoundButton(
                    icon: Icons.tune_rounded,
                    label: getTranslated('filter', context)!,
                    count: _getFilterCount(model),
                    onTap: model == null
                        ? null
                        : () => showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (_) =>
                                  const WalletFilterBottomSheetWidget(),
                            ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: model?.walletTransactionList == null
                    ? const TransactionShimmer()
                    : model!.walletTransactionList!.isEmpty
                        ? const NoInternetOrDataScreenWidget(
                            padding: EdgeInsets.only(top: 40),
                            isNoInternet: false,
                            message: 'no_transaction_history',
                            icon: Images.noTransactionIcon,
                          )
                        : PaginatedListView(
                            scrollController: scrollController,
                            onPaginate: (offset) async =>
                                wallet.getTransactionList(
                              offset ?? 1,
                              startDate: model.startDate,
                              endDate: model.endDate,
                              filterBy: model.filterBy,
                              transactionTypes: model.transactionTypes,
                            ),
                            totalSize: model.totalSize,
                            offset: model.offset,
                            itemView: WalletLedger(
                                transactions: model.walletTransactionList!),
                          ),
              ),
            ],
    );
  }

  int _getFilterCount(WalletTransactionModel? walletTransactionModel) {
    if (walletTransactionModel == null) return 0;

    final int nonNullFiltersCount = [
      walletTransactionModel.filterBy,
      walletTransactionModel.startDate,
    ].whereType<Object>().length;

    final int transactionTypesCount =
        walletTransactionModel.transactionTypes?.length ?? 0;

    return nonNullFiltersCount + transactionTypesCount;
  }
}