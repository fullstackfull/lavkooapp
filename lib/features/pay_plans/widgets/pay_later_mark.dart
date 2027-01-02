import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/pay_plans/domain/models/pay_plans.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The logo a company gives its merchants, as it is. Where the shop has none, the name of the company in letters of the app: a logo is never
/// drawn after.
class PayLaterMark extends StatelessWidget {
  const PayLaterMark(this.company, {super.key});

  final PayLaterCompany company;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final name = Text(company.name,
        textDirection: directionOf(company.name),
        style: textBold.copyWith(fontSize: 15, color: look.palette.text));
    final own = look.isDark ? company.byNight : company.byDay;
    final logo = own ?? company.byDay ?? company.byNight;
    if (logo == null) return name;

    final picture = Semantics(
      label: company.name,
      image: true,
      child: SizedBox(
        width: 72,
        height: 26,
        child: CustomImageWidget(
            image: logo, drawnWidth: 72, fit: BoxFit.contain, instead: name),
      ),
    );

    // The one that is there was drawn for the other ground, so it gets that ground.
    return own != null
        ? picture
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
                color: company.byDay != null ? Colors.white : Colors.black,
                borderRadius: BorderRadius.circular(7)),
            child: picture,
          );
  }
}
