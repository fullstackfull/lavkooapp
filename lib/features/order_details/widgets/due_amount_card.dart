import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What is still open since the shop changed an order. What the customer has to pay is the lamp of the page, with its button; what comes
/// back to them is only told.
class AmountDueCard extends StatelessWidget {
  final String price;
  final String title;
  final String description;
  final String? buttonText;
  final Function? onTap;
  final bool? showButton;

  const AmountDueCard({
    super.key,
    required this.price,
    required this.title,
    required this.description,
    required this.buttonText,
    required this.onTap,
    this.showButton = false,
  });

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final isToBePaid = showButton!;
    final ink = isToBePaid ? look.garden.lampCardInk : look.palette.text;

    return LavkooPane(
      kind: isToBePaid ? PaneKind.lamp : PaneKind.pane,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: tajawalHeavy.copyWith(fontSize: 16, color: ink)),
        const SizedBox(height: 2),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: LavkooMoney(price, size: 38, color: ink, smallColor: ink),
        ),
        const SizedBox(height: 4),
        Text(description,
            style:
                textRegular.copyWith(fontSize: 14, height: 1.55, color: ink)),
        if (isToBePaid) ...[
          const SizedBox(height: 16),
          LavkooButton(
              look: look,
              label: buttonText!,
              color: look.garden.lampCardInk,
              textColor: look.night.garden.sandBright,
              onTap: () => onTap!()),
        ],
      ]),
    );
  }
}
