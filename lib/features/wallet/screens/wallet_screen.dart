import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/features/wallet/domain/models/wallet_transaction_model.dart';
import 'package:syriapharmacy/features/wallet/widgets/wallet_bonus_widget.dart';
import 'package:syriapharmacy/features/wallet/widgets/wallet_card_widget.dart';
import 'package:syriapharmacy/features/wallet/widgets/wallet_filter_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/wallet/widgets/wallet_ledger.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

class WalletScreen extends StatefulWidget {
  final bool isBacButtonExist;
  const WalletScreen({super.key, this.isBacButtonExist = true});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final ScrollController scrollController = ScrollController();
  late final bool isGuestMode = !context.read<AuthController>().isLoggedIn();

  @override
  void initState() {
    super.initState();
    if (isGuestMode) return;
    final wallet = context.read<WalletController>()
      ..getTransactionList(1, isUpdate: false);
    context.read<ProfileController>().getUserInfo(context);
    wallet.getWalletBonusBannerList();
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletController>();
    final model = wallet.walletTransactionModel;
    final hasBonuses =
        context.read<SplashController>().configModel?.addFundsToWallet == 1;

    return LavkooPage(
      screen: 'shop-wallet',
      title: getTranslated('wallet', context)!,
      controller: scrollController,
      onRefresh: isGuestMode ? null : () => wallet.getTransactionList(1),
      hasBack: widget.isBacButtonExist,
      slivers: isGuestMode
          ? const [
              SliverFillRemaining(
                  hasScrollBody: false,
                  child:
                      NotLoggedInWidget(fromPage: RouterHelper.walletScreen)),
            ]
          : [
              SliverList.list(children: [
                const WalletCardWidget(),
                if (hasBonuses) const WalletBonusWidget(),
                LavkooHeading(
                  getTranslated('wallet_history', context)!,
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 10, 6),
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
              ]),
              _ledger(wallet),
            ],
    );
  }

  Widget _ledger(WalletController wallet) {
    final model = wallet.walletTransactionModel;
    final transactions = model?.walletTransactionList;

    if (transactions?.isNotEmpty ?? false) {
      return LavkooPager(
        controller: scrollController,
        onPaginate: (offset) => wallet.getTransactionList(
          offset,
          startDate: model.startDate,
          endDate: model.endDate,
          filterBy: model.filterBy,
          transactionTypes: model.transactionTypes,
        ),
        totalSize: model!.totalSize,
        offset: model.offset,
        sliver: SliverToBoxAdapter(
            child: WalletLedger(transactions: transactions!)),
      );
    }

    return SliverToBoxAdapter(
      child: wallet.isLedgerMissing
          ? LavkooAskAgain(onAsk: () => wallet.getTransactionList(1))
          : transactions == null
              ? const WalletLedgerBones()
              : LavkooEmpty(
                  scene: LavkooScene.receipt,
                  size: 140,
                  title: getTranslated('no_transaction_history', context)!),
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
