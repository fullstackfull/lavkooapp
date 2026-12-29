import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// One of the few things that turn the whole shop: what stands now is what is read first, and a touch opens the others.
class SettingDoor extends StatelessWidget {
  const SettingDoor(
      {super.key,
      required this.title,
      required this.value,
      required this.picture,
      required this.onTap});

  final String title;
  final String value;
  final Widget picture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return LavkooPane(
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
            height: 42,
            child: Align(
                alignment: AlignmentDirectional.centerStart, child: picture)),
        const SizedBox(height: 12),
        Text(title,
            style: textRegular.copyWith(
                fontSize: 14, height: 1.4, color: look.garden.secondInk)),
        Text(value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: tajawalHeavy.copyWith(
                fontSize: 18, height: 1.35, color: look.palette.text)),
      ]),
    );
  }
}
