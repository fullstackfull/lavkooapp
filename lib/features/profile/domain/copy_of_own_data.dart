import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// How far the copy is that a customer asked for.
enum CopyState { none, preparing, ready }

/// The copy of everything the shop keeps of a customer. The shop writes it when it is asked, keeps it for some days, and gives it to nobody
/// but the customer; the token says who that is.
class CopyOfOwnData {
  const CopyOfOwnData(this._client);

  final DioClient _client;

  /// Null on a shop that writes no copies yet. Throws where the shop did not answer.
  Future<(CopyState, DateTime?)?> state() async {
    try {
      return _read(await _client.get(AppConstants.ownDataCopy));
    } on DioException catch (refused) {
      if (refused.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  /// Asks for one. A shop that wrote one a short while ago says how far that is.
  Future<(CopyState, DateTime?)?> ask() async =>
      _read(await _client.post(AppConstants.ownDataCopy));

  /// The file, in the app's own temporary folder, for as long as it takes to hand it on. Null where the shop has none any more.
  Future<File?> file() async {
    final List<int> written;
    try {
      final Response<dynamic> answer = await _client.get(
          AppConstants.ownDataCopyDownload,
          options: Options(responseType: ResponseType.bytes));
      written = (answer.data as List<dynamic>).cast<int>();
    } on DioException catch (refused) {
      if (refused.response?.statusCode == 404) return null;
      rethrow;
    }

    return File(path.join((await getTemporaryDirectory()).path, 'my-data.json'))
        .writeAsBytes(written, flush: true);
  }

  static (CopyState, DateTime?)? _read(Response<dynamic> answer) =>
      switch (answer.data) {
        {'state': final String told} => (
            CopyState.values.asNameMap()[told] ?? CopyState.none,
            DateTime.tryParse('${(answer.data as Map)['expires_at']}')
                ?.toLocal()
          ),
        _ => null,
      };
}
