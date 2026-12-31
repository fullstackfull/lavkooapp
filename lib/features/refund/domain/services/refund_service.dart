import 'package:syriapharmacy/features/refund/domain/repositories/refund_repository_interface.dart';
import 'package:syriapharmacy/features/refund/domain/services/refund_service_interface.dart';
import 'package:image_picker/image_picker.dart';

class RefundService implements RefundServiceInterface {
  RefundRepositoryInterface refundRepositoryInterface;
  RefundService({required this.refundRepositoryInterface});

  @override
  Future getRefundInfo(int? orderDetailsId) async {
    return await refundRepositoryInterface.getRefundInfo(orderDetailsId);
  }

  @override
  Future getRefundResult(int? orderDetailsId) async {
    return refundRepositoryInterface.getRefundResult(orderDetailsId);
  }

  @override
  Future refundRequest(int? orderDetailsId, double? amount, String refundReason,
      List<XFile?> file,
      {Map<String, String> more = const {}, bool isAGuest = false}) async {
    return await refundRepositoryInterface.refundRequest(
        orderDetailsId, amount, refundReason, file,
        more: more, isAGuest: isAGuest);
  }

  @override
  Future askForASecondLook(
          int refundId, String message, List<XFile?> images) async =>
      await refundRepositoryInterface.askForASecondLook(
          refundId, message, images);

  @override
  Future guestOrder(String what, Map<String, dynamic> asked) async =>
      await refundRepositoryInterface.guestOrder(what, asked);
}
