import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_chosen_field.dart';
import 'package:syriapharmacy/features/address/controllers/address_places_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_place_models.dart';
import 'package:syriapharmacy/features/address/widgets/delivery_postcode_widget.dart';
import 'package:syriapharmacy/features/address/widgets/place_sheet.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Where an address lies, asked as its country has it: the country, then the levels of that country, then the parts it is completed by. It
/// stands in both forms of an address, and only where the shop serves its places.
class PlacesOfAnAddress extends StatefulWidget {
  const PlacesOfAnAddress({
    super.key,
    required this.places,
    required this.city,
    required this.district,
    required this.postcode,
    required this.nationalAddress,
    required this.hasFixedPostcodes,
  });

  final AddressPlacesController places;

  /// What is written by hand, which the page keeps with the address.
  final TextEditingController city;
  final TextEditingController district;
  final TextEditingController postcode;
  final TextEditingController nationalAddress;

  /// Whether the shop brings its parcels to postcodes of its own choosing.
  final bool hasFixedPostcodes;

  @override
  State<PlacesOfAnAddress> createState() => _PlacesOfAnAddressState();
}

class _PlacesOfAnAddressState extends State<PlacesOfAnAddress> {
  String? _thanks;
  String? _language;

  AddressPlacesController get _places => widget.places;

  /// The names are in the language they were asked for in. The places themselves stay, for they are known by their numbers.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (_language != null && _language != language) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _places.nameAgain();
      });
    }
    _language = language;
  }

  String _said(String key) => getTranslated(key, context)!;

  void _chooseCountry(DeliveryCountry country) {
    if (country.code == _places.country) return;
    for (final written in [
      widget.city,
      widget.district,
      widget.postcode,
      widget.nationalAddress,
    ]) {
      written.clear();
    }
    _thanks = null;
    _places.chooseCountry(country.code);
  }

  /// A district belongs to the city it was written for.
  void _choose(AddressPlace place) {
    final before = _places.town?.id;
    _thanks = null;
    _places.choose(place);
    if (before != null && before != _places.town?.id) widget.district.clear();
    if (_places.town != null) widget.city.clear();
  }

  Future<void> _propose() async {
    final name = widget.city.text.trim();
    if (name.isEmpty) return;
    String said;
    try {
      said = await _places.propose(name) ?? _said('missing_area_noted');
    } catch (_) {
      said = _said('places_did_not_come');
    }
    if (mounted) setState(() => _thanks = said);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _places,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (_places.countries.isNotEmpty) _country(),
            ...switch (_places.are) {
              PlacesAre.onTheirWay => const [
                  LavkooBones(
                      child: Column(spacing: 12, children: [
                    LavkooBone(height: 56),
                    LavkooBone(height: 56)
                  ]))
                ],
              PlacesAre.outOfReach => [_outOfReach()],
              PlacesAre.here => _fields(),
            },
          ],
        ),
      );

  Widget _country() => LavkooChosenField<DeliveryCountry>(
        label: _said('country'),
        isRequired: true,
        choices: _places.countries,
        chosen: _places.countries
            .where((country) => country.code == _places.country)
            .firstOrNull,
        nameOf: (country) => country.name,
        whenMissing: _said('country_is_required'),
        onChoose: _chooseCountry,
      );

  /// The address cannot be kept meanwhile: what it lies in would be lost in silence.
  Widget _outOfReach() => FormField<bool>(
        validator: (_) => _said('places_did_not_come'),
        builder: (field) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            _words(_said('places_did_not_come'), isWarning: field.hasError),
            LavkooButton(
              look: LavkooLook.of(context),
              isQuiet: true,
              label: _said('try_again'),
              onTap: _places.askAgain,
            ),
          ],
        ),
      );

  Widget _words(String words, {bool isWarning = false}) {
    final palette = LavkooLook.of(context).palette;

    return Semantics(
      liveRegion: true,
      child: Text(
        words,
        style: textRegular.copyWith(
          fontSize: 14,
          height: 1.5,
          color: isWarning ? palette.error : palette.mutedText,
        ),
      ),
    );
  }

  List<Widget> _fields() {
    final form = _places.form;

    return [
      if (!form.mayDeliver)
        _words(_said('no_delivery_to_this_country'), isWarning: true),
      if (form.hasPlaces) ...[
        if (form.levels.length > 1) _quickSearch(),
        for (final (at, level) in form.levels.indexed) _level(at, level),
        if (_places.isPutAway)
          _words(_said('place_is_offered_no_more'), isWarning: true),
        _myAreaIsMissing(),
        if (_places.isMissing)
          _words(_said(_places.isCityWritten
              ? 'write_your_area_yourself'
              : 'choose_what_your_area_lies_in')),
      ],
      if (_places.isCityWritten) _city(),
      if (form.hasPlaces && _places.isCityWritten && form.mayPropose)
        ..._tellTheShop(),
      if (form.district.isShown)
        CustomTextFieldWidget(
          labelText: form.district.label ?? _said('address_district'),
          inputType: TextInputType.streetAddress,
          controller: widget.district,
        ),
      if (widget.hasFixedPostcodes)
        DeliveryPostcodeWidget(postcode: widget.postcode)
      else if (form.postcode.isShown)
        _formed(
          form.postcode,
          widget.postcode,
          label: 'zip_code',
          wrong: 'postcode_looks_wrong',
        ),
      if (form.nationalAddress.isShown)
        _formed(
          form.nationalAddress,
          widget.nationalAddress,
          label: 'national_address',
          hint: 'national_address_hint',
          wrong: 'national_address_looks_wrong',
          isInCapitals: true,
        ),
    ];
  }

  Widget _quickSearch() => LavkooChosenField<AddressPlace>(
        label: _said('find_your_area'),
        icon: Icons.search_rounded,
        nameOf: (place) => place.name,
        askWith: (context) => PlaceSheet.open(
          context,
          PlaceSheet(
            title: _said('find_your_area'),
            hint: _said('find_your_area_hint'),
            fewestLetters: 2,
            tellsWhereItLies: true,
            ask: (words, after) => _places.source.places(
              country: _places.country,
              words: words,
              after: after,
            ),
          ),
        ),
        onChoose: _choose,
      );

  Widget _level(int at, AddressLevel level) {
    final isLast = at == _places.form.levels.length - 1;
    final isNeeded = level.isRequired || !_places.isMissing;

    return LavkooChosenField<AddressPlace>(
      // Another country has another level in its place, with nothing chosen and nothing wrong yet.
      key: ValueKey('${_places.country}-${level.level}'),
      label: level.label,
      isRequired: isNeeded,
      nameOf: (place) => place.name,
      chosen: isLast && _places.isPutAway ? null : _places.chosen[at],
      whenMissing: isNeeded ? _said('address_catalog_choice_required') : null,
      askWith: (context) => PlaceSheet.open(
        context,
        PlaceSheet(
          title: level.label,
          chosen: _places.chosen[at],
          ask: (words, after) => _places.source.places(
            country: _places.country,
            parentId: _places.parentOf(at),
            level: level.level,
            words: words,
            after: after,
          ),
        ),
      ),
      onChoose: _places.mayBeChosen(at) ? _choose : null,
    );
  }

  Widget _myAreaIsMissing() => Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          onPressed: () => _places.setMissing(!_places.isMissing),
          child: Text(_said('my_area_is_not_listed'),
              style: textBold.copyWith(
                  fontSize: 15,
                  color: LavkooLook.of(context).palette.text,
                  decoration: TextDecoration.underline)),
        ),
      );

  /// The one name that is written for it is the city of the address, and what the shop is told is missing.
  Widget _city() => CustomTextFieldWidget(
      required: true,
      labelText: _said(_places.isMissing ? 'name_of_the_missing_area' : 'city'),
      inputType: TextInputType.streetAddress,
      controller: widget.city,
      validator: (value) =>
          ValidateCheck.validateEmptyText(value, 'city_is_required'));

  List<Widget> _tellTheShop() => [
        if (_thanks case final thanks?)
          _words(thanks)
        else
          LavkooButton(
              look: LavkooLook.of(context),
              isQuiet: true,
              label: _said('tell_the_shop_it_is_missing'),
              onTap: _propose),
      ];

  /// A part that is looked at for its form alone.
  Widget _formed(
    AddressPart part,
    TextEditingController controller, {
    required String label,
    required String wrong,
    String? hint,
    bool isInCapitals = false,
  }) =>
      CustomTextFieldWidget(
        key: ValueKey('${_places.country}-$label'),
        required: part.isRequired,
        labelText: _said(label),
        hintText: hint == null ? null : _said(hint),
        controller: controller,
        capitalization: isInCapitals
            ? TextCapitalization.characters
            : TextCapitalization.none,
        inputFormatters: [LengthLimitingTextInputFormatter(14)],
        validator: (value) {
          final written = value?.trim() ?? '';
          if (written.isEmpty) return part.isRequired ? _said(wrong) : null;

          return part.pattern?.hasMatch(written) ?? true ? null : _said(wrong);
        },
      );
}
