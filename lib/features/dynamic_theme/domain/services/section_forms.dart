import 'package:dio/dio.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';

/// What the shop answered to a form of a section, in its own words where it said any.
typedef FormAnswer = ({bool isTaken, String? message});

/// Sends what a customer wrote in a section's form to the address the section names.
class SectionForms {
  const SectionForms({required this.dioClient});

  final DioClient dioClient;

  Future<FormAnswer> send(
      SectionSource source, Map<String, dynamic> written) async {
    try {
      final response = await dioClient.post(source.endpoint!, data: written);
      return (
        isTaken: response.statusCode == 200,
        message: _messageOf(response.data)
      );
    } on DioException catch (error) {
      // A 422 says which field it is about and why; whatever else went wrong is not a customer's
      // to read.
      final response = error.response;
      return (
        isTaken: false,
        message: response?.statusCode == 422 ? _messageOf(response!.data) : null
      );
    } catch (_) {
      return (isTaken: false, message: null);
    }
  }

  static String? _messageOf(dynamic answer) {
    if (answer is! Map) return null;
    final said = switch (answer['errors']) {
      final Map<dynamic, dynamic> byField => byField.values.firstOrNull,
      final List<dynamic> all => all.firstOrNull,
      _ => answer['message'],
    };
    final first = switch (said) {
      final List<dynamic> several => several.firstOrNull,
      {'message': final message} => message,
      _ => said,
    };

    return first is String && first.trim().isNotEmpty ? first : null;
  }
}
