import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_field_plate.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/helper/country_code_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The flag of a country, with the code its telephone numbers begin with or with its name; a touch opens the sheet of all countries.
class CodePickerWidget extends StatefulWidget {
  const CodePickerWidget({super.key, this.initialSelection, this.onChanged})
      : isNamed = false,
        label = null;

  /// A field of a form that a country is chosen in by its name.
  const CodePickerWidget.named(
      {super.key, this.label, this.initialSelection, this.onChanged})
      : isNamed = true;

  final String? label;

  /// A country by its two letters, its telephone code or its name.
  final String? initialSelection;
  final ValueChanged<CountryCode>? onChanged;

  /// Whether the country is written by its name.
  final bool isNamed;

  @override
  State<CodePickerWidget> createState() => _CodePickerWidgetState();
}

class _CodePickerWidgetState extends State<CodePickerWidget> {
  List<CountryCode> _countries = [
    for (final country in codes) CountryCode.fromJson(country)
  ];
  late CountryCode _chosen = _find(widget.initialSelection);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _callThemInTheReadersLanguage();
    CountryCodeHelper.readNames().then((_) {
      if (mounted) setState(_callThemInTheReadersLanguage);
    });
  }

  void _callThemInTheReadersLanguage() {
    CountryCode called(CountryCode country) => CountryCode(
        name: CountryCodeHelper.nameOf(context, country.name!),
        code: country.code,
        dialCode: country.dialCode,
        flagUri: country.flagUri);

    _countries = [for (final country in _countries) called(country)];
    _chosen = _chosen.code!.isEmpty ? _find(_chosen.name) : called(_chosen);
  }

  @override
  void didUpdateWidget(CodePickerWidget before) {
    super.didUpdateWidget(before);
    if (before.initialSelection != widget.initialSelection) {
      _chosen = _find(widget.initialSelection);
    }
  }

  CountryCode _find(String? written) {
    if (written == null) return _countries.first;
    final sought = (CountryCodeHelper.codeOf(written) ?? written).toUpperCase();

    return _countries.firstWhere(
      (country) =>
          country.code!.toUpperCase() == sought ||
          country.dialCode == written ||
          country.name!.toUpperCase() == sought,
      // A country written another way than the list writes it ("Saudi Arabia") is shown as it was written, never as the first of the list.
      orElse: () => widget.isNamed
          ? CountryCode(name: written, code: '', dialCode: '')
          : _countries.first,
    );
  }

  Future<void> _choose() async {
    final taken = await showModalBottomSheet<CountryCode>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CountrySheet(
          countries: _countries, chosen: _chosen, areNamed: widget.isNamed),
    );
    if (taken == null || !mounted) return;
    setState(() => _chosen = taken);
    widget.onChanged?.call(taken);
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final written = textMedium.copyWith(fontSize: 16, color: palette.text);
    final flag = _chosen.flagUri == null ? null : CountryFlag(_chosen);
    final turn = Icon(Icons.keyboard_arrow_down_rounded,
        size: 20, color: palette.mutedText);

    return InkWell(
      onTap: _choose,
      borderRadius: look.inputCorners,
      child: widget.isNamed
          ? InputDecorator(
              decoration: fieldPlate(look,
                  label: widget.label,
                  before: flag == null
                      ? null
                      : Padding(
                          padding: const EdgeInsetsDirectional.only(
                              start: 16, end: 10),
                          child: Center(widthFactor: 1, child: flag)),
                  after: turn),
              child: Text(_chosen.toCountryStringOnly(),
                  overflow: TextOverflow.ellipsis, style: written),
            )
          : Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 13, 8, 13),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (flag != null) ...[flag, const SizedBox(width: 9)],
                Text('$_chosen',
                    textDirection: TextDirection.ltr, style: written),
                turn,
              ]),
            ),
    );
  }
}

class CountryFlag extends StatelessWidget {
  const CountryFlag(this.country, {super.key, this.width = 24});

  final CountryCode country;
  final double width;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Image.asset(country.flagUri!,
            package: 'country_code_picker',
            width: width,
            height: width * .7,
            fit: BoxFit.cover,
            excludeFromSemantics: true),
      );
}

/// All countries, narrowed by what is written over them.
class _CountrySheet extends StatefulWidget {
  const _CountrySheet(
      {required this.countries, required this.chosen, required this.areNamed});

  final List<CountryCode> countries;
  final CountryCode chosen;

  /// By their names alone, without the code of the telephone.
  final bool areNamed;

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  String _sought = '';

  bool _isSought(CountryCode country) =>
      country.name!.toUpperCase().contains(_sought) ||
      country.dialCode!.contains(_sought) ||
      country.code!.toUpperCase().contains(_sought);

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final found = widget.countries.where(_isSought).toList();

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .8,
      child: LavkooSheet(
        title: getTranslated('choose_country', context),
        isScrolled: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              onChanged: (written) =>
                  setState(() => _sought = written.trim().toUpperCase()),
              style: textMedium.copyWith(fontSize: 16, color: palette.text),
              decoration: InputDecoration(
                hintText: getTranslated('search_country', context),
                prefixIcon: const Icon(Icons.search_rounded, size: 22),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: found.length,
              itemBuilder: (context, index) => _row(context, found[index]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _row(BuildContext context, CountryCode country) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final isChosen = country.code == widget.chosen.code;

    return Semantics(
      selected: isChosen,
      child: InkWell(
        onTap: () => Navigator.of(context).pop(country),
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          color: isChosen ? look.garden.strongFill : null,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(children: [
            CountryFlag(country, width: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Text(country.toCountryStringOnly(),
                  style: (isChosen ? textBold : textRegular)
                      .copyWith(fontSize: 16, color: palette.text)),
            ),
            if (!widget.areNamed)
              Text(country.dialCode!,
                  textDirection: TextDirection.ltr,
                  style: look.figure(16, color: look.garden.secondInk)),
          ]),
        ),
      ),
    );
  }
}
