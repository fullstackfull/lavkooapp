import 'package:dio/dio.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/exception/api_error_handler.dart';
import 'package:syriapharmacy/features/wholesale/domain/wholesale_standing.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// Reads how a customer stands with the prices for businesses, and asks for them.
class WholesaleRepository {
  const WholesaleRepository({required this.dioClient});

  final DioClient dioClient;

  /// Null where the shop did not answer, or offers no such prices any more.
  Future<WholesaleStanding?> stands() async {
    try {
      return _read(await dioClient.get(AppConstants.wholesaleUri));
    } on Exception catch (error) {
      ApiErrorHandler.getMessage(error);
      return null;
    }
  }

  /// Gives back how the customer stands now, or why the shop would not take the request.
  Future<(WholesaleStanding?, String?)> ask(
      {required String businessName,
      required String businessNumber,
      required String note}) async {
    try {
      return (
        _read(await dioClient.post(AppConstants.wholesaleUri, data: {
          'business_name': businessName,
          'business_number': businessNumber,
          'note': note,
        })),
        null
      );
    } on Exception catch (error) {
      final refusal = error is DioException ? error.response?.data : null;
      return (
        null,
        switch (refusal) {
          {'message': final String words} when words.isNotEmpty => words,
          _ => '${ApiErrorHandler.getMessage(error) ?? ''}',
        }
      );
    }
  }

  WholesaleStanding? _read(Response<dynamic> answer) => switch (answer.data) {
        final Map<dynamic, dynamic> body => WholesaleStanding.fromAnswer(body),
        _ => null,
      };
}
