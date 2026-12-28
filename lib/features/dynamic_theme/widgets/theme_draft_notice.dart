import 'package:flutter/material.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Says, on the home page itself, that what is on it is an unpublished draft (J-V1).
///
/// A preview looks exactly like the shop, which is the point of it and also its one danger: a
/// merchant walking around with the phone has to be able to tell, at a glance, whether they are
/// looking at their draft or at what their customers can already see. So the page says which.
///
/// Shown only while the SERVER answered a draft (`DynamicThemeController.isShowingADraft`), never
/// because this app asked for one: a token the server refused is answered with the published page,
/// and a notice over the real shop would be the worst possible moment to be wrong.
class ThemeDraftNotice extends StatelessWidget {
  const ThemeDraftNotice({super.key, this.margin = EdgeInsets.zero});

  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooPane(
      kind: PaneKind.solid,
      outline: const RibbonOutline(),
      margin: margin,
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
      child: Row(children: [
        Icon(Icons.visibility_outlined, size: 22, color: look.palette.warning),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            getTranslated('theme_draft_preview_notice', context) ?? '',
            style: textMedium.copyWith(
                fontSize: 14, height: 1.5, color: look.palette.text),
          ),
        ),
      ]),
    );
  }
}
