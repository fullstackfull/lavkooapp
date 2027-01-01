import 'package:dio/dio.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/features/pay_plans/domain/models/pay_plans.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// Asks the shop what may be paid later. It starts no payment and asks no company about a person.
abstract interface class PayPlansRepositoryInterface {
  /// [company] asks for the plan of that one alone. Throws where no answer came.
  Future<PayPlans> plansFor(PlansAsked asked,
      {required String? guest, String? company, CancelToken? until});
}

class PayPlansRepository implements PayPlansRepositoryInterface {
  const PayPlansRepository({required this.dioClient});

  final DioClient dioClient;

  @override
  Future<PayPlans> plansFor(PlansAsked asked,
      {required String? guest, String? company, CancelToken? until}) async {
    final query = {
      ...asked.query,
      if (guest != null && asked.isOfTheBasket) 'guest_id': guest,
      if (company != null) 'provider': company,
    };
    final answer = asked.isOfTheBasket
        ? await dioClient.post(AppConstants.payPlansOfTheBasketUri,
            data: query, cancelToken: until)
        : await dioClient.get(
            '${AppConstants.payPlansOfAProductUri}${asked.product}',
            queryParameters: query,
            cancelToken: until);

    return PayPlans.fromJson(answer.data as Map<String, dynamic>);
  }
}
