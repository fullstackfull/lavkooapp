import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Fields of a form that belong together, under what they are about.
class LavkooFieldGroup extends StatelessWidget {
  const LavkooFieldGroup(
    this.title, {
    super.key,
    this.note,
    required this.children,
    this.padding = const EdgeInsets.only(bottom: 26),
  });

  final String title;
  final String? note;
  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Padding(
      padding: padding,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          header: true,
          child: Text(title,
              style: textBold.copyWith(
                  fontSize: 16, height: 1.4, color: look.garden.sandText)),
        ),
        if (note case final note?)
          Text(note,
              style: textRegular.copyWith(
                  fontSize: 14, height: 1.5, color: look.palette.mutedText)),
        for (final child in children) ...[
          const SizedBox(height: 12),
          child,
        ],
      ]),
    );
  }
}
