import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_search_field.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The field a section is searched with, for what already stands in it.
class FindField extends StatelessWidget {
  const FindField({
    super.key,
    required this.label,
    required this.hint,
    required this.onWanted,
  });

  final String label;
  final String hint;
  final ValueChanged<String> onWanted;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Semantics(
      label: getTranslated(label, context),
      child: TextField(
        onChanged: (words) => onWanted(words.trim()),
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        textInputAction: TextInputAction.search,
        autocorrect: false,
        style: textMedium.copyWith(fontSize: 15, color: look.palette.text),
        decoration: LavkooSearchField.drawnOn(
          look,
          hint: getTranslated(hint, context) ?? '',
          before: Icon(Icons.search_rounded, color: look.garden.sandText),
        ),
      ),
    );
  }
}

/// One of several names a customer chooses between.
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.name,
    required this.isChosen,
    required this.onTap,
  });

  final String name;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      LavkooChip(name, isOn: isChosen, onTap: onTap);
}

/// [words] as they are compared: Arabic is typed with and without its small marks, and with one
/// alef for another.
String plainWords(String words) => words
    .toLowerCase()
    .replaceAll(RegExp('[\u0640\u064b-\u0655\u0670]'), '')
    .replaceAll(RegExp('[\u0622\u0623\u0625\u0671]'), '\u0627')
    .replaceAll('\u0649', '\u064a')
    .replaceAll('\u0629', '\u0647')
    .trim();
