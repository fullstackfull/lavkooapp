import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/features/address/domain/models/address_place_models.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// Where the form of an address takes its places from. Every question throws where the shop was not reached or did not answer it: nobody may
/// read a cut line as "there are no cities".
abstract class AddressPlacesSource {
  Future<List<DeliveryCountry>> countries();

  Future<AddressFormOfACountry> form(String country);

  Future<AddressPlacePage> places({
    required String country,
    int? parentId,
    String? level,
    String words = '',
    String? after,
  });

  /// One place by its number, whichever page of a list it stands on. Null where the country has none of that number.
  Future<AddressPlace?> place({required String country, required int id});

  /// Tells the shop the name of a place its lists miss, and nothing of who misses it. What the shop says to it.
  Future<String?> propose({
    required String country,
    required String name,
    int? parentId,
  });
}

class AddressPlacesRepository implements AddressPlacesSource {
  const AddressPlacesRepository({required this.dioClient});

  final DioClient dioClient;

  static const int _page = 30;

  @override
  Future<List<DeliveryCountry>> countries() async => DeliveryCountry.listFrom(
        (await dioClient.get(AppConstants.addressCountriesUri)).data,
      );

  @override
  Future<AddressFormOfACountry> form(String country) async =>
      AddressFormOfACountry.fromJson(
        (await dioClient.get(
          AppConstants.addressFormUri,
          queryParameters: {'country': country},
        ))
            .data,
      );

  @override
  Future<AddressPlacePage> places({
    required String country,
    int? parentId,
    String? level,
    String words = '',
    String? after,
  }) async {
    final answer = await dioClient.get(
      AppConstants.addressPlacesUri,
      queryParameters: {
        'country': country,
        'limit': _page,
        if (parentId != null) 'parent_id': parentId,
        if (level != null) 'level': level,
        if (words.isNotEmpty) 'q': words,
        if (after != null) 'after': after,
      },
    );

    return AddressPlacePage.fromJson(answer.data);
  }

  @override
  Future<AddressPlace?> place({
    required String country,
    required int id,
  }) async {
    final answer = await dioClient.get(
      '${AppConstants.addressPlacesUri}/$id',
      queryParameters: {'country': country},
    );

    return AddressPlace.fromJson(
      answer.data is Map ? answer.data['place'] : null,
    );
  }

  @override
  Future<String?> propose({
    required String country,
    required String name,
    int? parentId,
  }) async {
    final answer = await dioClient.post(
      AppConstants.addressMissingPlacesUri,
      data: {
        'country': country,
        'name': name,
        if (parentId != null) 'parent_id': parentId,
      },
    );
    final said = answer.data is Map ? answer.data['message'] : null;

    return said is String && said.isNotEmpty ? said : null;
  }
}
