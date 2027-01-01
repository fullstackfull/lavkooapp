import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/address/domain/models/address_place_models.dart';
import 'package:syriapharmacy/features/address/domain/repositories/address_places_repository.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

enum PlacesAre { onTheirWay, here, outOfReach }

/// The places of one form of an address, for as long as the form is open: the country, the levels it has, and what was chosen on each.
class AddressPlacesController with ChangeNotifier {
  AddressPlacesController({required this.source, this.settings});

  final AddressPlacesSource source;

  /// Where the country and the place of an address that is being written outlive the app. Nothing where they are not to.
  final SharedPreferences? settings;

  PlacesAre _are = PlacesAre.onTheirWay;
  AddressFormOfACountry _form = const AddressFormOfACountry();
  List<DeliveryCountry> _countries = const [];
  List<AddressPlace?> _chosen = const [];
  String _country = '';
  bool _isMissing = false;
  bool _isPutAway = false;
  bool _isGone = false;
  bool _isNew = true;
  int _asked = 0;

  /// The last place of the address that is opened, and what it is to be found by when the shop is asked again.
  int? _opensAt;

  PlacesAre get are => _are;

  AddressFormOfACountry get form => _form;

  List<DeliveryCountry> get countries => _countries;

  /// Two letters.
  String get country => _country;

  /// What is chosen on each level of the country.
  List<AddressPlace?> get chosen => _chosen;

  /// Whether the customer said that their area is in no list.
  bool get isMissing => _isMissing;

  /// Whether the place of a saved address is offered no more, so that another has to be chosen.
  bool get isPutAway => _isPutAway;

  AddressPlace? get deepest => _chosen.nonNulls.lastOrNull;

  /// The city is written by hand where the shop holds no places, and where the area is in none of its lists.
  bool get isCityWritten =>
      _are == PlacesAre.here &&
      (!_form.hasPlaces || (_isMissing && !_form.levels.last.isRequired));

  int? get regionId => deepest?.regionId;

  int? get cityId => deepest?.cityId;

  /// The number of the place itself: what the shop is told. The two above are of its older lists, and a place of its directory has neither.
  int? get placeId => deepest?.id;

  /// The town that is chosen, or null while it is a wider place or none.
  AddressPlace? get town => deepest?.isATown ?? false ? deepest : null;

  /// What the address keeps as the name of its city beside the number.
  String? get cityName => town?.name;

  /// What a list of this level lies under, or null where the level above it is not chosen yet.
  int? parentOf(int level) => level == 0 ? null : _chosen[level - 1]?.id;

  bool mayBeChosen(int level) => level == 0 || _chosen[level - 1] != null;

  /// Opens the form: on the address that is changed, on what was being written when the app was closed, or on the country of the shop.
  Future<void> open({required String country, AddressModel? existing}) async {
    _opensAt = existing?.placeId ?? existing?.cityId;
    _isNew = existing == null;
    // An old address whose city was only ever written is kept as it is, and its place may be chosen now.
    _isMissing =
        !_isNew && _opensAt == null && (existing?.city ?? '').isNotEmpty;
    var opensOn = country;
    if (existing == null) {
      final kept = settings?.getString(AppConstants.addressDraft)?.split(':') ??
          const [];
      if (kept.length == 2 && kept.first.length == 2) {
        opensOn = kept.first;
        _opensAt = int.tryParse(kept.last);
      }
    }
    _country = opensOn;
    await askAgain();
  }

  Future<void> nameAgain() {
    _countries = const [];

    return askAgain();
  }

  Future<void> askAgain() async {
    final mine = ++_asked;
    _are = PlacesAre.onTheirWay;
    notifyListeners();
    try {
      final (countries, form) = await (
        _countries.isEmpty ? source.countries() : Future.value(_countries),
        source.form(_country),
      ).wait;
      if (_isGone || mine != _asked) return;
      final place = _opensAt == null ? null : await _opened(_opensAt!);
      if (_isGone || mine != _asked) return;
      _countries = countries;
      _form = form;
      _chosen = List.filled(form.hasPlaces ? form.levels.length : 0, null);
      _isPutAway = false;
      if (place != null && form.hasPlaces) _open(place);
      _are = PlacesAre.here;
    } catch (_) {
      if (_isGone || mine != _asked) return;
      _are = PlacesAre.outOfReach;
    }
    notifyListeners();
  }

  /// A place the shop does not know in this country any more is no reason to keep the form shut: it opens empty, and another is chosen.
  Future<AddressPlace?> _opened(int id) async {
    try {
      return await source.place(country: _country, id: id);
    } on FormatException {
      return null;
    } catch (error) {
      if (isRefusal(error)) return null;
      rethrow;
    }
  }

  /// Whether the shop answered that there is no such thing, as against not being reached.
  @visibleForTesting
  static bool isRefusal(Object error) {
    try {
      // The client of the shop wraps its errors in more than one way; all of them carry the answer under the same name.
      return const [404, 422].contains((error as dynamic).response?.statusCode);
    } catch (_) {
      return false;
    }
  }

  void _open(AddressPlace place) {
    _putAbove(place);
    final level = _levelOf(place);
    if (level == -1) return;
    _chosen[level] = place;
    _isPutAway = !place.isOffered && level == _chosen.length - 1;
    _isMissing = _isMissing || !place.isATown;
  }

  int _levelOf(AddressPlace place) =>
      _form.levels.indexWhere((level) => level.level == place.level);

  void _putAbove(AddressPlace place) {
    for (final (at, above) in place.path.indexed) {
      final level = _levelOf(above);
      if (level == -1 || _chosen[level]?.id == above.id) continue;
      _chosen[level] = AddressPlace(
        id: above.id,
        level: above.level,
        name: above.name,
        path: place.path.sublist(0, at),
        regionId: place.regionId,
      );
    }
  }

  /// Another country has other places: nothing of the one before stays.
  Future<void> chooseCountry(String code) async {
    if (code == _country) return;
    _country = code;
    _opensAt = null;
    _isMissing = false;
    _chosen = const [];
    _keep();
    await askAgain();
  }

  /// What was chosen under the place stays only where it lies in it.
  void choose(AddressPlace place) {
    final level = _levelOf(place);
    if (level == -1) return;
    for (var below = level + 1; below < _chosen.length; below++) {
      final held = _chosen[below];
      if (held != null && !held.path.any((above) => above.id == place.id)) {
        _chosen[below] = null;
      }
    }
    _putAbove(place);
    _chosen[level] = place;
    _isPutAway = false;
    _isMissing = level < _chosen.length - 1 && !place.hasChildren;
    _keep();
    notifyListeners();
  }

  /// The customer says that their area is in no list, or looks again. The place above it stays.
  void setMissing(bool isMissing) {
    _isMissing = isMissing;
    if (isMissing && _chosen.length > 1) _chosen[_chosen.length - 1] = null;
    _isPutAway = false;
    _keep();
    notifyListeners();
  }

  Future<String?> propose(String name) => source.propose(
        country: _country,
        name: name,
        parentId: _chosen.length > 1
            ? _chosen.sublist(0, _chosen.length - 1).nonNulls.lastOrNull?.id
            : null,
      );

  /// An address that is changed is with the shop already: only a new one is kept on the phone until it is there.
  void _keep() {
    _opensAt = deepest?.id;
    if (_isNew) {
      settings?.setString(
          AppConstants.addressDraft, '$_country:${_opensAt ?? ''}');
    }
  }

  /// The address is kept with the shop, so the phone keeps nothing of it.
  void forgetTheDraft() => settings?.remove(AppConstants.addressDraft);

  @override
  void dispose() {
    _isGone = true;
    super.dispose();
  }
}
