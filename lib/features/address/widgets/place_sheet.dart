import 'dart:async';

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_field_plate.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/address/domain/models/address_place_models.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The places of one level, a page at a time: what is looked for is written over them and asked of the shop, and the next page is fetched as the
/// list nears its end. A page that did not come says so, with a way to ask again, and is never shown as an empty list.
class PlaceSheet extends StatefulWidget {
  const PlaceSheet({
    super.key,
    required this.title,
    required this.ask,
    this.chosen,
    this.tellsWhereItLies = false,
    this.fewestLetters = 0,
    this.hint,
  });

  final String title;
  final Future<AddressPlacePage> Function(String words, String? after) ask;
  final AddressPlace? chosen;

  /// Whether a row says what its place lies in: where the list goes over more than one of them.
  final bool tellsWhereItLies;

  /// How many letters have to be written before the shop is asked.
  final int fewestLetters;
  final String? hint;

  static Future<AddressPlace?> open(BuildContext context, PlaceSheet sheet) =>
      showModalBottomSheet<AddressPlace>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => sheet,
      );

  @override
  State<PlaceSheet> createState() => _PlaceSheetState();
}

class _PlaceSheetState extends State<PlaceSheet> {
  static const Duration _whileWriting = Duration(milliseconds: 300);
  static const double _nearTheEnd = 300;

  final ScrollController _list = ScrollController();
  final List<AddressPlace> _places = [];
  Timer? _writing;
  String _words = '';
  String? _next;
  NoPlaces _whyNone = NoPlaces.notFound;
  bool _isAsking = false;
  bool _isCut = false;
  int _asked = 0;

  bool get _isTooShort => _words.length < widget.fewestLetters;

  @override
  void initState() {
    super.initState();
    _list.addListener(() {
      if (_list.position.extentAfter < _nearTheEnd) _goOn();
    });
    if (!_isTooShort) _ask(null);
  }

  @override
  void dispose() {
    _writing?.cancel();
    _list.dispose();
    super.dispose();
  }

  void _goOn() {
    if (_next != null && !_isAsking && !_isCut) _ask(_next);
  }

  void _write(String written) {
    _writing?.cancel();
    _writing = Timer(_whileWriting, () {
      if (!mounted || written.trim() == _words) return;
      _words = written.trim();
      if (_isTooShort) {
        _asked++;
        setState(() {
          _places.clear();
          _isAsking = _isCut = false;
        });
      } else {
        _ask(null);
      }
    });
  }

  Future<void> _ask(String? after) async {
    final mine = ++_asked;
    setState(() {
      _isAsking = true;
      _isCut = false;
      if (after == null) {
        _places.clear();
        _next = null;
      }
    });
    try {
      final page = await widget.ask(_words, after);
      if (!mounted || mine != _asked) return;
      final known = {for (final place in _places) place.id};
      setState(() {
        _places.addAll(page.places.where((place) => known.add(place.id)));
        _next = page.next;
        _whyNone = page.whyNone;
        _isAsking = false;
      });
    } catch (_) {
      if (!mounted || mine != _asked) return;
      setState(() {
        _isAsking = false;
        _isCut = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .8,
        child: LavkooSheet(
          title: widget.title,
          isScrolled: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  autofocus: widget.fewestLetters > 0,
                  onChanged: _write,
                  decoration: fieldPlate(
                    LavkooLook.of(context),
                    hint: widget.hint ?? getTranslated('search', context),
                    before: const Padding(
                      padding: EdgeInsetsDirectional.only(start: 14, end: 8),
                      child: Icon(Icons.search_rounded, size: 22),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _isTooShort ? const SizedBox.shrink() : _found(context),
              ),
            ],
          ),
        ),
      );

  Widget _found(BuildContext context) {
    if (_places.isEmpty && !_isAsking && !_isCut) {
      return SingleChildScrollView(
        child: LavkooEmpty(
          scene: LavkooScene.searchNone,
          title: switch (_whyNone) {
            NoPlaces.notFound => getTranslated(
                'nothing_called',
                context,
              )!
                  .replaceAll('{words}', _words),
            NoPlaces.notLoaded => getTranslated(
                'places_are_not_loaded',
                context,
              )!,
            NoPlaces.noSuchLevel => getTranslated(
                'country_has_no_such_level',
                context,
              )!,
          },
        ),
      );
    }

    return ListView.builder(
      controller: _list,
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom + 12,
      ),
      itemCount: _places.length + 1,
      itemBuilder: (context, at) => at == _places.length
          ? _end(context)
          : _PlaceRow(
              _places[at],
              isChosen: _places[at].id == widget.chosen?.id,
              isLined: at > 0,
              tellsWhereItLies: widget.tellsWhereItLies,
            ),
    );
  }

  Widget _end(BuildContext context) {
    final look = LavkooLook.of(context);
    if (_isAsking) {
      return LavkooBones(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 26,
            children: [
              for (final share in const [.5, .7, .4])
                LavkooBone.line(18, share: share),
            ],
          ),
        ),
      );
    }
    if (!_isCut) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        spacing: 12,
        children: [
          Text(
            getTranslated('places_did_not_come', context)!,
            textAlign: TextAlign.center,
            style: textMedium.copyWith(
              fontSize: 15,
              height: 1.5,
              color: look.palette.text,
            ),
          ),
          LavkooButton(
            look: look,
            isQuiet: true,
            label: getTranslated('try_again', context)!,
            onTap: () => _ask(_places.isEmpty ? null : _next),
          ),
        ],
      ),
    );
  }
}

/// One place on its line: its name, the name people of the other language know it by, and where it lies.
class _PlaceRow extends StatelessWidget {
  const _PlaceRow(
    this.place, {
    required this.isChosen,
    required this.isLined,
    required this.tellsWhereItLies,
  });

  final AddressPlace place;
  final bool isChosen;
  final bool isLined;
  final bool tellsWhereItLies;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final quiet = textRegular.copyWith(
      fontSize: 14,
      height: 1.4,
      color: palette.mutedText,
    );
    final where = place.path.map((above) => above.name).join(' › ');

    return Semantics(
      selected: isChosen,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: InkWell(
        onTap: () {
          if (!isChosen) LavkooTouch.selection();
          Navigator.of(context).pop(place);
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: isLined
              ? BoxDecoration(
                  border: Border(top: BorderSide(color: look.garden.line)),
                )
              : null,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      textDirection: directionOf(place.name),
                      style: (isChosen ? textBold : textMedium).copyWith(
                        fontSize: 16,
                        height: 1.4,
                        color: palette.text,
                      ),
                    ),
                    if (place.otherName.isNotEmpty &&
                        place.otherName != place.name)
                      Text(
                        place.otherName,
                        textDirection: directionOf(place.otherName),
                        style: quiet,
                      ),
                    if (tellsWhereItLies && where.isNotEmpty)
                      Text(where, style: quiet),
                  ],
                ),
              ),
              if (isChosen)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 12),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 24,
                    color: look.garden.sandText,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
