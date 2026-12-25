import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/basewidget/custom_asset_image_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/images.dart';

class SupportTicketTypeWidget extends StatefulWidget {
  const SupportTicketTypeWidget({super.key});

  @override
  State<SupportTicketTypeWidget> createState() =>
      _SupportTicketTypeWidgetState();
}

class _SupportTicketTypeWidgetState extends State<SupportTicketTypeWidget> {
  List<TicketModel> issueTypeList = [
    TicketModel(Images.websiteProblem, 'website_problem'),
    TicketModel(Images.partnerRequest, 'partner_request'),
    TicketModel(Images.complaint, 'complaint'),
    TicketModel(Images.infoQuery, 'info_inquiry'),
  ];

  @override
  Widget build(BuildContext context) => LavkooSheet(
        title: getTranslated('select_your_category', context),
        child: Column(children: [
          for (final (index, issue) in issueTypeList.indexed)
            LavkooRow(
                title: getTranslated(issue.title, context)!,
                picture: CustomAssetImageWidget(issue.icon,
                    width: 24, height: 24, fit: BoxFit.contain),
                onTap: () {
                  RouterHelper.getAddTicketRoute(
                      action: RouteAction.push,
                      ticketModel: issue,
                      categoryIndex: index);
                  Navigator.of(context).pop();
                }),
        ]),
      );
}

class TicketModel {
  final String icon;
  final String title;

  TicketModel(this.icon, this.title);

  factory TicketModel.fromJson(Map<String, dynamic> json) {
    return TicketModel(
      json['icon'] as String,
      json['title'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'icon': icon,
      'title': title,
    };
  }
}
