import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_ledger_filter.dart';
import 'package:syriapharmacy/features/loyaltyPoint/controllers/loyalty_point_controller.dart';
import 'package:syriapharmacy/features/loyaltyPoint/domain/models/loyalty_point_model.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:provider/provider.dart';

class LoyaltyFilterBottomSheetWidget extends StatefulWidget {
  const LoyaltyFilterBottomSheetWidget({super.key});

  @override
  State<LoyaltyFilterBottomSheetWidget> createState() =>
      _LoyaltyFilterBottomSheetWidgetState();
}

class _LoyaltyFilterBottomSheetWidgetState
    extends State<LoyaltyFilterBottomSheetWidget> {
  @override
  void initState() {
    super.initState();

    Provider.of<LoyaltyPointController>(context, listen: false)
        .initFilterData();
  }

  @override
  Widget build(BuildContext context) {
    final ledger = context.watch<LoyaltyPointController>();

    return LavkooLedgerFilter(
      kind: ledger.selectedFilterBy,
      onKind: (kind) => ledger.setSelectedProductType(type: kind),
      start: ledger.startDate,
      end: ledger.endDate,
      onDates: (start, end) =>
          ledger.setSelectedDate(startDate: start, endDate: end),
      sources: AppConstants.loyaltyEarnTypeList,
      chosen: ledger.selectedEarnByList ?? const [],
      onSource: ledger.onUpdateEarnBy,
      isLoading: ledger.loyaltyPointModel == null,
      onClear: () {
        if (_isClearFilterData(ledger.loyaltyPointModel)) {
          ledger.getLoyaltyPointList(context, 1);
        }
      },
      onApply: _canFilter()
          ? () => ledger.getLoyaltyPointList(context, 1,
              transactionTypes: ledger.selectedEarnByList?.toList(),
              endDate: ledger.endDate,
              startDate: ledger.startDate,
              filterBy: ledger.selectedFilterBy)
          : null,
    );
  }

  bool _canFilter() {
    final loyaltyProvider =
        Provider.of<LoyaltyPointController>(context, listen: false);

    if (loyaltyProvider.loyaltyPointModel == null) return true;

    // Check if transaction types match
    final areTransactionTypesEqual = loyaltyProvider
                .selectedEarnByList?.length ==
            loyaltyProvider.loyaltyPointModel?.transactionTypes?.length &&
        loyaltyProvider.selectedEarnByList?.toSet().containsAll(
                loyaltyProvider.loyaltyPointModel?.transactionTypes?.toSet() ??
                    {}) ==
            true;

    // Check other conditions directly
    return !(areTransactionTypesEqual) ||
        loyaltyProvider.endDate != loyaltyProvider.loyaltyPointModel?.endDate ||
        loyaltyProvider.startDate !=
            loyaltyProvider.loyaltyPointModel?.startDate ||
        loyaltyProvider.selectedFilterBy !=
            loyaltyProvider.loyaltyPointModel?.filterBy;
  }

  bool _isClearFilterData(LoyaltyPointModel? loyaltyModel) {
    return loyaltyModel?.startDate != null ||
        loyaltyModel?.endDate != null ||
        (loyaltyModel?.transactionTypes?.isNotEmpty ?? false) ||
        (loyaltyModel?.filterBy != null &&
            (loyaltyModel?.filterBy?.isNotEmpty ?? false));
  }
}
