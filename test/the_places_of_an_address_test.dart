import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/address/controllers/address_places_controller.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/features/address/domain/models/address_place_models.dart';
import 'package:syriapharmacy/features/address/domain/repositories/address_places_repository.dart';
import 'package:syriapharmacy/features/address/widgets/places_of_an_address.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';

/// A shop that holds two governorates of Egypt with a hundred and twenty invented villages in the first, and no place of Germany.
class _Shop implements AddressPlacesSource {
  bool isCut = false;
  String language = 'en';
  final List<String> asked = [];
  final List<(String, String, int?)> proposed = [];

  static const int regions = 1000000000;

  Map<String, dynamic> _region(int id, String en, String ar) => {
        'id': regions + id,
        'level': 'region',
        'name': language == 'ar' ? ar : en,
        'name_ar': ar,
        'name_en': en,
        'path': const <dynamic>[],
        'selectable': false,
        'has_children': true,
        'region_id': id,
        'city_id': null,
      };

  late final List<Map<String, dynamic>> _regions = [
    _region(1, 'North Sample', 'العينة الشمالية'),
    _region(2, 'South Sample', 'العينة الجنوبية'),
  ];

  Map<String, dynamic> _city(int id, int region, String en, String ar) => {
        'id': id,
        'level': 'city',
        'name': language == 'ar' ? ar : en,
        'name_ar': ar,
        'name_en': en,
        'path': [
          {
            'id': regions + region,
            'level': 'region',
            'name': language == 'ar'
                ? _regions[region - 1]['name_ar']
                : _regions[region - 1]['name_en'],
          }
        ],
        'selectable': id != 500,
        'has_children': false,
        'region_id': region,
        'city_id': id,
      };

  List<Map<String, dynamic>> get _cities => [
        for (var number = 1; number <= 120; number++)
          _city(number, 1, 'Village $number', 'قرية $number'),
        _city(300, 1, 'Twin', 'توأم'),
        _city(301, 2, 'Twin', 'توأم'),
      ];

  void _answer(String what) {
    asked.add(what);
    if (isCut) throw const SocketException('no line');
  }

  @override
  Future<List<DeliveryCountry>> countries() async {
    _answer('countries');

    return DeliveryCountry.listFrom({
      'countries': [
        {
          'code': 'EG',
          'name': language == 'ar' ? 'مصر' : 'Egypt',
          'name_en': 'Egypt'
        },
        {
          'code': 'DE',
          'name': language == 'ar' ? 'ألمانيا' : 'Germany',
          'name_en': 'Germany'
        },
      ]
    });
  }

  @override
  Future<AddressFormOfACountry> form(String country) async {
    _answer('form $country');

    return AddressFormOfACountry.fromJson({
      'levels': country == 'EG'
          ? [
              {'level': 'region', 'label': 'Governorate', 'required': false},
              {'level': 'city', 'label': 'City or village', 'required': false},
            ]
          : const <dynamic>[],
      'has_places': country == 'EG',
      'may_deliver': true,
      'may_propose': true,
      'fields': {
        'district': {'state': 'optional', 'label': 'District'},
        'postal_code': {
          'state': 'optional',
          'pattern': country == 'EG' ? r'^\d{5}$' : null
        },
        'national_address': {'state': 'hidden', 'pattern': null},
      },
    });
  }

  @override
  Future<AddressPlacePage> places({
    required String country,
    int? parentId,
    String? level,
    String words = '',
    String? after,
  }) async {
    _answer('places $parentId "$words" after $after');
    final rows = (words.isEmpty && parentId == null ? _regions : _cities)
        .where((row) =>
            parentId == null || (row['path'] as List).first['id'] == parentId)
        .where((row) => '${row['name_en']} ${row['name_ar']}'.contains(words))
        .toList();
    final from = int.parse(after ?? '0');

    return AddressPlacePage.fromJson({
      'places': rows.skip(from).take(30).toList(),
      'next': from + 30 < rows.length ? '${from + 30}' : null,
      'state': 'not_found',
    });
  }

  @override
  Future<AddressPlace?> place(
      {required String country, required int id}) async {
    _answer('place $id');
    final row = [
      ..._regions,
      ..._cities,
      _city(500, 1, 'Old Town', 'البلدة القديمة'),
      {
        ..._city(2000000007, 1, 'World Town', 'بلدة العالم'),
        'region_id': null,
        'city_id': null,
      },
    ].where((row) => row['id'] == id).firstOrNull;
    if (row == null) {
      final request = RequestOptions(path: '/');
      throw DioException(
          requestOptions: request,
          response: Response(requestOptions: request, statusCode: 404));
    }

    return AddressPlace.fromJson(row);
  }

  @override
  Future<String?> propose(
      {required String country, required String name, int? parentId}) async {
    proposed.add((country, name, parentId));

    return 'Noted';
  }
}

void main() {
  late _Shop shop;
  late AddressPlacesController places;
  late SharedPreferences settings;
  final fields = [for (var at = 0; at < 4; at++) TextEditingController()];
  final form = GlobalKey<FormState>();

  Widget page() => Material(
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: PlacesOfAnAddress(
                places: places,
                city: fields[0],
                district: fields[1],
                postcode: fields[2],
                nationalAddress: fields[3],
                hasFixedPostcodes: false),
          ),
        ),
      );

  Future<void> wait(WidgetTester tester) async {
    for (var turn = 0; turn < 8; turn++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester tester,
      {AddressModel? existing,
      Locale locale = const Locale('en'),
      String country = 'EG'}) async {
    shop.language = locale.languageCode;
    await ScreenHarness.open(tester,
        screen: page(), locale: locale, screenSize: const Size(390, 900));
    await places.open(country: country, existing: existing);
    await wait(tester);
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    settings = await SharedPreferences.getInstance();
    shop = _Shop();
    places = AddressPlacesController(source: shop, settings: settings);
    for (final field in fields) {
      field.clear();
    }
  });

  testWidgets(
      'the village that stands a hundred and first is reached by going on, a page at a time',
      (tester) async {
    await open(tester);
    await tester.tap(find.text('Governorate *', findRichText: true),
        warnIfMissed: false);
    await wait(tester);
    await tester.tap(find.text('North Sample'), warnIfMissed: false);
    await wait(tester);
    await tester.tap(find.text('City or village *', findRichText: true),
        warnIfMissed: false);
    await wait(tester);

    expect(
        shop.asked.where(
            (question) => question.startsWith('places ${_Shop.regions + 1}')),
        hasLength(1),
        reason: 'the phone holds one page and not the country');
    await tester.scrollUntilVisible(find.text('Village 101'), 400,
        scrollable: find.byType(Scrollable).last, maxScrolls: 100);
    await tester.tap(find.text('Village 101'), warnIfMissed: false);
    await wait(tester);

    expect((places.regionId, places.cityId, places.cityName),
        (1, 101, 'Village 101'));
    expect(shop.asked, contains('places ${_Shop.regions + 1} "" after 90'));
  });

  testWidgets(
      'a village is found by its Arabic name, and two of one name are told apart by where they lie',
      (tester) async {
    await open(tester);
    await tester.tap(find.text(words('en', 'find_your_area')),
        warnIfMissed: false);
    await wait(tester);
    await tester.enterText(find.byType(TextField).last, 'توأم');
    await wait(tester);

    expect(find.text('Twin'), findsNWidgets(2));
    expect(find.text('North Sample'), findsOneWidget);
    await tester.tap(find.text('South Sample'), warnIfMissed: false);
    await wait(tester);

    expect((places.regionId, places.cityId), (2, 301));
  });

  testWidgets('a line that is cut is said, and is never an empty list',
      (tester) async {
    await open(tester);
    shop.isCut = true;
    await tester.tap(find.text('Governorate *', findRichText: true),
        warnIfMissed: false);
    await wait(tester);

    expect(find.text(words('en', 'places_did_not_come')), findsOneWidget);
    shop.isCut = false;
    await tester.tap(find.text(words('en', 'try_again')), warnIfMissed: false);
    await wait(tester);
    expect(find.text('North Sample'), findsOneWidget);
  });

  testWidgets(
      'a form that did not come keeps the address from being saved without its place',
      (tester) async {
    shop.isCut = true;
    await open(tester);

    expect(places.are, PlacesAre.outOfReach);
    expect(form.currentState!.validate(), isFalse);
    shop.isCut = false;
    await tester.tap(find.text(words('en', 'try_again')), warnIfMissed: false);
    await wait(tester);
    expect(places.are, PlacesAre.here);
  });

  testWidgets('an old address opens on its place by its number',
      (tester) async {
    await open(tester,
        existing:
            AddressModel(id: 4, country: 'Egypt', regionId: 1, cityId: 101));

    expect(places.chosen.map((place) => place?.name),
        ['North Sample', 'Village 101']);
    expect(
        shop.asked.where((question) => question.startsWith('places')), isEmpty);
    expect(form.currentState!.validate(), isTrue);
    expect(settings.getString(AppConstants.addressDraft), isNull,
        reason: 'an address that is changed is no draft');
  });

  testWidgets(
      'a town of the directory is told by its own number and never as a city',
      (tester) async {
    const town = 2000000007;
    await open(tester,
        existing: AddressModel(id: 4, country: 'Egypt', placeId: town));

    expect((places.placeId, places.regionId, places.cityId, places.cityName),
        (town, null, null, 'World Town'));
    expect(places.isMissing, isFalse);
    expect(form.currentState!.validate(), isTrue);
    final sent = AddressModel(placeId: places.placeId).toJson();
    expect(sent['place_id'], town);
    expect(sent.keys, isNot(contains('city_id')));
    expect(AddressModel().toJson().keys, isNot(contains('place_id')));
  });

  testWidgets(
      'a place that was put away is named, and another has to be chosen',
      (tester) async {
    await open(tester,
        existing: AddressModel(id: 4, country: 'Egypt', cityId: 500));

    expect(places.isPutAway, isTrue);
    expect(find.text(words('en', 'place_is_offered_no_more')), findsOneWidget);
    expect(form.currentState!.validate(), isFalse);
  });

  testWidgets('a place the country does not know opens the form empty',
      (tester) async {
    await open(tester,
        existing: AddressModel(id: 4, country: 'Egypt', cityId: 999999));

    expect(places.are, PlacesAre.here);
    expect(places.deepest, isNull);
  });

  testWidgets('an old address of a written city stays as it was written',
      (tester) async {
    fields[0].text = 'Somewhere';
    await open(tester,
        existing: AddressModel(id: 4, country: 'Egypt', city: 'Somewhere'));

    expect(places.isCityWritten, isTrue);
    expect(find.text('Somewhere'), findsOneWidget);
    expect(form.currentState!.validate(), isTrue);
  });

  testWidgets('another governorate clears only what does not lie in it',
      (tester) async {
    await open(tester,
        existing: AddressModel(id: 4, country: 'Egypt', cityId: 101));
    final north = places.chosen.first!;
    places.choose(north);
    expect(places.cityId, 101);

    final south = (await shop.places(country: 'EG')).places.last;
    places.choose(south);
    expect((places.regionId, places.cityId), (2, null));
  });

  testWidgets('a country without lists is written by hand', (tester) async {
    await open(tester);
    await places.chooseCountry('DE');
    await wait(tester);

    expect(find.text('Governorate *', findRichText: true), findsNothing);
    expect(places.isCityWritten, isTrue);
    expect(form.currentState!.validate(), isFalse);
    fields[0].text = 'Musterstadt';
    expect(form.currentState!.validate(), isTrue);
  });

  testWidgets(
      'a missing area is written by hand, and the shop is told its name and nothing else',
      (tester) async {
    await open(tester);
    places.choose((await shop.places(country: 'EG')).places.first);
    await tester.pump();
    await tester.tap(find.text(words('en', 'my_area_is_not_listed')),
        warnIfMissed: false);
    await wait(tester);
    fields[0].text = 'New Hamlet';
    await tester.tap(find.text(words('en', 'tell_the_shop_it_is_missing')),
        warnIfMissed: false);
    await wait(tester);

    expect(shop.proposed, [('EG', 'New Hamlet', _Shop.regions + 1)]);
    expect(find.text('Noted'), findsOneWidget);
    expect(places.regionId, 1);
  });

  testWidgets('a postcode is looked at for its form alone', (tester) async {
    await open(tester,
        existing: AddressModel(id: 4, country: 'Egypt', cityId: 101));
    fields[2].text = '12';
    expect(form.currentState!.validate(), isFalse);
    fields[2].text = '12345';
    expect(form.currentState!.validate(), isTrue);
  });

  testWidgets('what was chosen outlives the app and a change of language',
      (tester) async {
    await open(tester);
    places.choose((await shop.place(country: 'EG', id: 101))!);
    expect(settings.getString(AppConstants.addressDraft), 'EG:101');

    places = AddressPlacesController(source: shop, settings: settings);
    await open(tester, locale: const Locale('ar'), country: 'DE');

    expect((places.country, places.cityId, places.cityName),
        ('EG', 101, 'قرية 101'));
    places.forgetTheDraft();
    expect(settings.getString(AppConstants.addressDraft), isNull);
  });

  testWidgets('large letters on a small phone in both directions',
      (tester) async {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      shop = _Shop();
      places = AddressPlacesController(source: shop);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      shop.language = locale.languageCode;
      await ScreenHarness.open(tester,
          screen: page(), locale: locale, screenSize: const Size(320, 640));
      await places.open(
          country: 'EG', existing: AddressModel(country: 'Egypt', cityId: 101));
      await wait(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(words(locale.languageCode, 'find_your_area')),
          warnIfMissed: false);
      await wait(tester);
      await tester.enterText(find.byType(TextField).last, 'Twin');
      await wait(tester);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });

  test('a shop that serves no places is read as one that does not', () {
    expect(ConfigModel.fromJson(const {}).offersPlaces, isFalse);
    expect(
        ConfigModel.fromJson(const {
          'unified_address': {'mode': 'soft'}
        }).offersPlaces,
        isFalse);
    expect(
        ConfigModel.fromJson(const {
          'unified_address': {
            'places': {'places_url': 'https://shop.example'}
          }
        }).offersPlaces,
        isTrue);
  });

  test('an answer that is no list is an error and not an empty one', () {
    expect(() => AddressPlacePage.fromJson(const {'message': 'down'}),
        throwsFormatException);
    expect(() => DeliveryCountry.listFrom(null), throwsFormatException);
    expect(
        AddressPlacePage.fromJson(
            const {'places': <dynamic>[], 'state': 'not_loaded'}).whyNone,
        NoPlaces.notLoaded);
    expect(
        AddressPlacePage.fromJson(
            const {'places': <dynamic>[], 'state': 'no_such_level'}).whyNone,
        NoPlaces.noSuchLevel);
  });
}
