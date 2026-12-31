import 'package:syriapharmacy/interface/repo_interface.dart';
import 'package:image_picker/image_picker.dart';

abstract class RefundRepositoryInterface implements RepositoryInterface {
  Future<dynamic> refundRequest(int? orderDetailsId, double? amount,
      String refundReason, List<XFile?> file,
      {Map<String, String> more = const {}, bool isAGuest = false});

  Future<dynamic> askForASecondLook(
      int refundId, String message, List<XFile?> images);

  /// [what] of an order placed without an account: `code`, `open`, `show` or `call-off`.
  Future<dynamic> guestOrder(String what, Map<String, dynamic> asked);

  Future<dynamic> getRefundInfo(int? orderDetailsId);

  Future<dynamic> getRefundResult(int? orderDetailsId);
}
