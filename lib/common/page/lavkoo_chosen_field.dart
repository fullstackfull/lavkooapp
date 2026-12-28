import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_field_plate.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A part of a form that is chosen and not written. It lies among the written ones like one of them, and a touch shows on a sheet what
/// there is to choose from.
class LavkooChosenField<T extends Object> extends StatelessWidget {
  const LavkooChosenField({
    super.key,
    required this.label,
    required this.choices,
    required this.nameOf,
    required this.onChoose,
    this.chosen,
    this.whenMissing,
    this.icon,
    this.isRequired = false,
  });

  final String label;
  final List<T> choices;
  final String Function(T choice) nameOf;
  final T? chosen;

  /// Nothing while something else has to be chosen first.
  final ValueChanged<T>? onChoose;

  /// What the form says under it while nothing is chosen; nothing where that is allowed.
  final String? whenMissing;
  final IconData? icon;
  final bool isRequired;

  Future<void> _ask(BuildContext context, FormFieldState<T> field) async {
    final taken = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _Choices(
          title: label, choices: choices, nameOf: nameOf, chosen: chosen),
    );
    if (taken == null) return;
    onChoose!(taken);
    if (context.mounted) field.didChange(taken);
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return FormField<T>(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (_) => chosen == null ? whenMissing : null,
      builder: (field) => Semantics(
        button: true,
        child: InkWell(
          onTap: onChoose == null ? null : () => _ask(context, field),
          borderRadius: look.inputCorners,
          child: InputDecorator(
            isEmpty: chosen == null,
            decoration: fieldPlate(look,
                    label: label,
                    isRequired: isRequired,
                    before: icon == null
                        ? null
                        : Padding(
                            padding: const EdgeInsetsDirectional.only(
                                start: 16, end: 10),
                            child: Icon(icon,
                                size: 21, color: look.garden.sandText)),
                    after: Icon(Icons.keyboard_arrow_down_rounded,
                        size: 22, color: palette.mutedText))
                .copyWith(
                    enabled: onChoose != null, errorText: field.errorText),
            child: Text(chosen == null ? '' : nameOf(chosen!),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textMedium.copyWith(
                    fontSize: 16, height: 1.4, color: palette.text)),
          ),
        ),
      ),
    );
  }
}

/// What there is to choose from. Where it is more than a few, over it is written what is looked for.
class _Choices<T extends Object> extends StatefulWidget {
  const _Choices(
      {required this.title,
      required this.choices,
      required this.nameOf,
      required this.chosen});

  final String title;
  final List<T> choices;
  final String Function(T choice) nameOf;
  final T? chosen;

  static const int _few = 10;

  @override
  State<_Choices<T>> createState() => _ChoicesState<T>();
}

class _ChoicesState<T extends Object> extends State<_Choices<T>> {
  String _sought = '';

  Widget _row(T choice) => LavkooChoice(
        title: widget.nameOf(choice),
        isChosen: choice == widget.chosen,
        onTap: () => Navigator.of(context).pop(choice),
      );

  @override
  Widget build(BuildContext context) {
    if (widget.choices.length <= _Choices._few) {
      return LavkooSheet(
          title: widget.title,
          rows: [for (final choice in widget.choices) _row(choice)]);
    }
    final found = [
      for (final choice in widget.choices)
        if (widget.nameOf(choice).toUpperCase().contains(_sought)) choice
    ];

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .8,
      child: LavkooSheet(
        title: widget.title,
        isScrolled: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              onChanged: (written) =>
                  setState(() => _sought = written.trim().toUpperCase()),
              decoration: fieldPlate(LavkooLook.of(context),
                  hint: getTranslated('search', context),
                  before: const Padding(
                      padding: EdgeInsetsDirectional.only(start: 14, end: 8),
                      child: Icon(Icons.search_rounded, size: 22))),
            ),
          ),
          Expanded(
            child: ListView.builder(
                itemCount: found.length,
                itemBuilder: (_, index) => _row(found[index])),
          ),
        ]),
      ),
    );
  }
}
