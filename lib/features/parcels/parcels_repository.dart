import 'package:dio/dio.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/features/parcels/parcels_of_an_order.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// Asks in how many parcels something comes. What is not answered is not told: an order is shown without it as before.
class ParcelsRepository {
  const ParcelsRepository({required this.dioClient, required this.guestId});

  final DioClient dioClient;
  final String? Function() guestId;

  Future<ParcelsOfAnOrder?> of(String orderId) async =>
      ParcelsOfAnOrder.fromAnswer(await _ask(AppConstants.parcelsOfAnOrderUri,
          about: {'order_id': orderId}));

  /// What the shop says before an order that will not come in one parcel, or null for every other basket.
  Future<String?> noticeOfTheBasket() async {
    final Object? answer = await _ask(AppConstants.noticeOfParcelsUri);

    return switch (answer) {
      {'mixed_provider_notice': {'message': final String words}}
          when words.trim().isNotEmpty =>
        words,
      _ => null,
    };
  }

  Future<Object?> _ask(String address,
      {Map<String, dynamic> about = const <String, dynamic>{}}) async {
    try {
      final Response answer = await dioClient.get(address,
          queryParameters: {...about, 'guest_id': guestId() ?? ''});
      return answer.data;
    } on Exception {
      return null;
    }
  }
}
