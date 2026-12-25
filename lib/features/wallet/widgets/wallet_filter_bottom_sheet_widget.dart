import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_ledger_filter.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/features/wallet/domain/models/wallet_transaction_model.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:provider/provider.dart';

class WalletFilterBottomSheetWidget extends StatefulWidget {
  const WalletFilterBottomSheetWidget({super.key});

  @override
  State<WalletFilterBottomSheetWidget> createState() =>
      _WalletFilterBottomSheetWidgetState();
}

class _WalletFilterBottomSheetWidgetState
    extends State<WalletFilterBottomSheetWidget> {
  @override
  void initState() {
    super.initState();
    Provider.of<WalletController>(context, listen: false).initFilterData();
  }

  @override
  Widget build(BuildContext context) {
    final ledger = context.watch<WalletController>();

    return LavkooLedgerFilter(
      kind: ledger.selectedFilterBy,
      onKind: (kind) => ledger.setSelectedProductType(type: kind),
      start: ledger.startDate,
      end: ledger.endDate,
      onDates: (start, end) =>
          ledger.setSelectedDate(startDate: start, endDate: end),
      sources: AppConstants.walletEarnTypeList,
      chosen: ledger.selectedEarnByList ?? const [],
      onSource: ledger.onUpdateEarnBy,
      isLoading: ledger.walletTransactionModel == null,
      onClear: () {
        if (_isClearFilterData(ledger.walletTransactionModel)) {
          ledger.getTransactionList(1);
        }
      },
      onApply: _canFilter()
          ? () => ledger.getTransactionList(1,
              transactionTypes: ledger.selectedEarnByList?.toList(),
              endDate: ledger.endDate,
              startDate: ledger.startDate,
              filterBy: ledger.selectedFilterBy)
          : null,
    );
  }

  bool _canFilter() {
    final WalletController walletController =
        Provider.of<WalletController>(context, listen: false);

    if (walletController.walletTransactionModel == null) return true;

    // Check if transaction types match
    final areTransactionTypesEqual = walletController
                .selectedEarnByList?.length ==
            walletController.walletTransactionModel?.transactionTypes?.length &&
        walletController.selectedEarnByList?.toSet().containsAll(
                walletController.walletTransactionModel?.transactionTypes
                        ?.toSet() ??
                    {}) ==
            true;

    // Check other conditions directly
    return !(areTransactionTypesEqual) ||
        walletController.endDate !=
            walletController.walletTransactionModel?.endDate ||
        walletController.startDate !=
            walletController.walletTransactionModel?.startDate ||
        walletController.selectedFilterBy !=
            walletController.walletTransactionModel?.filterBy;
  }

  bool _isClearFilterData(WalletTransactionModel? walletModel) {
    return walletModel?.startDate != null ||
        walletModel?.endDate != null ||
        (walletModel?.transactionTypes?.isNotEmpty ?? false) ||
        (walletModel?.filterBy != null &&
            (walletModel?.filterBy?.isNotEmpty ?? false));
  }
}
