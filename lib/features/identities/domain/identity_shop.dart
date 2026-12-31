import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart' show DioException;
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/domain/small_shops.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// An answer of the shop: what came, that it is not there (any more), or that nobody answered.
typedef IdentityAnswer<T> = ({T? came, bool isGone});

/// Asks the shop for its people and shops.
///
/// The config says whether it shows any, under `identities`. While it says nothing, as every older server does, no part of the app draws
/// or asks for one: whoever asks goes through [isOn] first.
class IdentityShop {
  IdentityShop({required this.dioClient});

  final DioClient dioClient;

  /// The kinds with a list of their own, or null while the shop shows no people.
  static final ValueNotifier<List<IdentityKind>?> kinds = ValueNotifier(null);

  static bool get isOn => kinds.value != null;

  /// What the config of the shop, or of the country the customer went to, says under `identities`.
  static void hear(Object? told) {
    kinds.value = told is! Map
        ? null
        : [
            if (told['kinds'] case final List<dynamic> all)
              ...all.map(IdentityKind.fromJson).nonNulls,
          ];
    if (!isOn) SmallShops.forget();
  }

  Future<IdentityAnswer<IdentityList>> list(String kind,
          {int page = 1, String words = '', bool onlyFollowed = false}) =>
      _ask('', IdentityList.fromJson, {
        'kind': kind,
        'page': page,
        if (words.isNotEmpty) 'q': words,
        if (onlyFollowed) 'followed': 1,
      });

  Future<IdentityAnswer<IdentityPage>> page(String slug) async {
    final answer =
        await _ask('/${Uri.encodeComponent(slug)}', IdentityPage.fromJson);
    if (answer.came != null || answer.isGone) {
      SmallShops.hear(slug, answer.came?.smallShop);
    }
    return answer;
  }

  /// Follows somebody or does so no longer, and tells how it stands then. Null where the shop did not take it.
  Future<({bool follows, int? followers})?> follow(String slug,
      {required bool follows}) async {
    try {
      final answer = await dioClient.post(
          '${AppConstants.identitiesUri}/${Uri.encodeComponent(slug)}/follow',
          data: {'follow': follows ? 1 : 0});
      final said = answer.data;
      return said is Map && said['follows'] is bool
          ? (
              follows: said['follows'] as bool,
              followers: int.tryParse('${said['followers']}')
            )
          : null;
    } catch (_) {
      return null;
    }
  }

  /// The products of the small shop of [slug], or those [words] find in it. Gone while it is closed.
  Future<IdentityAnswer<SmallShopGoods>> goods(String slug,
          {int page = 1, String words = ''}) =>
      _ask('/${Uri.encodeComponent(slug)}/goods', SmallShopGoods.fromJson, {
        'page': page,
        if (words.isNotEmpty) 'q': words,
      });

  Future<List<Identity>> called(String words) async =>
      (await _ask('', _people, {'q': words})).came ?? const [];

  Future<List<Identity>> whoChose(int product) async =>
      (await _ask('/who-chose/$product', _people)).came ?? const [];

  static List<Identity> _people(Object? json) =>
      Identity.listFrom(json is Map ? json['profiles'] : null);

  Future<IdentityAnswer<T>> _ask<T>(String path, T? Function(Object? json) read,
      [Map<String, dynamic>? asked]) async {
    if (!isOn) return (came: null, isGone: true);
    try {
      final answer = await dioClient.get('${AppConstants.identitiesUri}$path',
          queryParameters: asked);
      final came = read(answer.data);
      return (came: came, isGone: came == null);
    } catch (error) {
      return (came: null, isGone: statusOf(error) == 404);
    }
  }

  static int? statusOf(Object error) =>
      error is DioException ? error.response?.statusCode : null;
}
