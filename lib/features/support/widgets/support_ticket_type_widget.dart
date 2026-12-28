import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/support/domain/models/request_kind.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Four objects, one for each thing a request can be about.
class SupportTicketTypeWidget extends StatelessWidget {
  const SupportTicketTypeWidget({super.key});

  @override
  Widget build(BuildContext context) => LavkooSheet(
        title: getTranslated('what_is_it_about', context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Column(children: [
            for (var row = 0; row < RequestKind.values.length; row += 2) ...[
              if (row > 0) const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _Kind(RequestKind.values[row])),
                const SizedBox(width: 12),
                Expanded(child: _Kind(RequestKind.values[row + 1])),
              ]),
            ],
          ]),
        ),
      );
}

class _Kind extends StatelessWidget {
  const _Kind(this.kind);

  final RequestKind kind;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final name = getTranslated(kind.words, context)!;

    return LavkooPane(
      kind: PaneKind.inset,
      outline: RoundOutline(look.innerCorners),
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
      label: name,
      onTap: () {
        RouterHelper.getAddTicketRoute(
            action: RouteAction.push, categoryIndex: kind.index);
        Navigator.of(context).pop();
      },
      child: Column(children: [
        LavkooStill(kind.scene, size: 92),
        const SizedBox(height: 10),
        Text(name,
            textAlign: TextAlign.center,
            style:
                tajawalHeavy.copyWith(fontSize: 16, color: look.palette.text)),
      ]),
    );
  }
}
