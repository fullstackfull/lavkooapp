import 'package:flutter/material.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:url_launcher/url_launcher.dart';

/// The telephone and the e-mail address of the shop side by side; one it has not given is not drawn.
class LavkooCallOrWrite extends StatelessWidget {
  const LavkooCallOrWrite({super.key, this.telephone, this.email});

  final String? telephone;
  final String? email;

  static bool _isGiven(String? words) =>
      words != null && words.trim().isNotEmpty && words != 'null';

  /// Whether there is anything to draw.
  static bool isPossible({String? telephone, String? email}) =>
      _isGiven(telephone) || _isGiven(email);

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_isGiven(telephone))
          Expanded(
            child: _Way(
                icon: Icons.phone_outlined,
                name: getTranslated('call_us', context)!,
                at: telephone!,
                link: 'tel:$telephone'),
          ),
        if (_isGiven(telephone) && _isGiven(email)) const SizedBox(width: 12),
        if (_isGiven(email))
          Expanded(
            child: _Way(
                icon: Icons.mail_outline_rounded,
                name: getTranslated('mail_us', context)!,
                at: email!,
                link: 'mailto:$email'),
          ),
      ]));
}

class _Way extends StatelessWidget {
  const _Way(
      {required this.icon,
      required this.name,
      required this.at,
      required this.link});

  final IconData icon;
  final String name;
  final String at;
  final String link;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooPane(
      kind: PaneKind.inset,
      outline: RoundOutline(look.innerCorners),
      padding: const EdgeInsets.all(16),
      label: '$name $at',
      onTap: () =>
          launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Icon(icon, size: 26, color: look.garden.sandText),
        ),
        const SizedBox(height: 10),
        Text(name,
            style:
                tajawalHeavy.copyWith(fontSize: 16, color: look.palette.text)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(at,
              textDirection: TextDirection.ltr,
              style: textMedium.copyWith(
                  fontSize: 14.5, color: look.palette.mutedText)),
        ),
      ]),
    );
  }
}
