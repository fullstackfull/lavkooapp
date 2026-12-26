import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_style.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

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
    final style = ThemeStyle.of(context);
    OutlineInputBorder line(Color color, [double width = 1]) =>
        OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: BorderSide(color: color, width: width));

    return Semantics(
      label: getTranslated(label, context),
      child: TextField(
        onChanged: (words) => onWanted(words.trim()),
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        textInputAction: TextInputAction.search,
        autocorrect: false,
        style: TextStyle(color: style.textPrimary, fontSize: 15),
        decoration: InputDecoration(
          hintText: getTranslated(hint, context),
          hintStyle: TextStyle(color: style.mutedText, fontSize: 15),
          prefixIcon: Icon(Icons.search_rounded, color: style.mutedText),
          filled: true,
          fillColor: style.surface,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          enabledBorder: line(style.border),
          focusedBorder: line(style.primary, 2),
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
  Widget build(BuildContext context) {
    final style = ThemeStyle.of(context);

    return Semantics(
      selected: isChosen,
      button: true,
      child: Material(
        color: isChosen ? style.primary : style.surface,
        shape: StadiumBorder(
            side: BorderSide(color: isChosen ? style.primary : style.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Text(name,
                style: TextStyle(
                    color: isChosen
                        ? style.look.palette.onPrimary
                        : style.mutedText,
                    fontSize: 15,
                    fontWeight: isChosen ? FontWeight.w700 : FontWeight.w600)),
          ),
        ),
      ),
    );
  }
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
