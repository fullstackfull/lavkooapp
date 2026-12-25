import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:provider/provider.dart';

class PriorityBottomSheetWidget extends StatelessWidget {
  const PriorityBottomSheetWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final tickets = context.watch<SupportTicketController>();

    return LavkooSheet(
      title: getTranslated('select_priority', context),
      child: Column(children: [
        for (final (index, priority) in tickets.priority.indexed)
          LavkooChoice(
            title: getTranslated(priority, context) ?? '',
            isChosen: index == tickets.selectedPriorityIndex,
            onTap: () {
              Navigator.of(context).pop();
              tickets.setSelectedPriority(index);
            },
          ),
      ]),
    );
  }
}
