import 'dart:io';
import 'package:syriapharmacy/data/datasource/remote/upload.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/refund/domain/models/guest_order.dart';
import 'package:syriapharmacy/features/refund/domain/models/refund_info_model.dart';
import 'package:syriapharmacy/features/refund/domain/models/refund_result_model.dart';
import 'package:syriapharmacy/features/refund/domain/models/return_form.dart';
import 'package:syriapharmacy/features/refund/domain/services/refund_service_interface.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/helper/image_size_checker.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

class RefundController with ChangeNotifier {
  final RefundServiceInterface refundServiceInterface;
  RefundController({required this.refundServiceInterface});

  bool _isLoading = false;
  bool _isRefund = false;
  bool get isRefund => _isRefund;
  bool get isLoading => _isLoading;
  XFile? _imageFile;
  XFile? get imageFile => _imageFile;
  List<XFile?> refundImage = [];
  RefundInfoModel? _refundInfoModel;
  RefundInfoModel? get refundInfoModel => _refundInfoModel;
  RefundResultModel? _refundResultModel;
  RefundResultModel? get refundResultModel => _refundResultModel;

  int? _selectedOrderDetailsId;
  int? get getSelectedOrderDetailsId => _selectedOrderDetailsId;

  final Map<int, String> _refusals = {};

  /// The shop's own sentence, where it takes no request for this bought thing.
  String? refusalOf(int? orderDetailsId) => _refusals[orderDetailsId];

  bool isRefundRequestedFor(int orderDetailsId) {
    if (_refundInfoModel == null) return false;
    if (_selectedOrderDetailsId == orderDetailsId) {
      return _refundInfoModel?.alreadyRequested ?? false;
    }
    return false;
  }

  void pickRefundImage(bool isRemove) async {
    if (isRemove) {
      _imageFile = null;
      refundImage = [];
    } else {
      final imageFile = await ImageValidationHelper.validateAndPickImage(
        source: ImageSource.gallery,
        context: Get.context!,
      );

      if (imageFile != null && File(imageFile.path).existsSync()) {
        refundImage.add(imageFile);
      }
    }
    notifyListeners();
  }

  void removeRefundImage(int index) {
    if (index >= 0 && index < refundImage.length) {
      refundImage.removeAt(index);
    }
    notifyListeners();
  }

  /// Asks for the money of a line of an order back. The shop answers a request it takes and one it refuses in the same way, so it is asked
  /// afterwards whether it has one. A refused one stays as it was written, and the shop's own sentence says why.
  Future<void> refundRequest(
      String orderId, int orderDetailsId, double? amount, String refundReason,
      {ReturnChoice choice = const ReturnChoice()}) async {
    setSelectedOrderDetailsId(orderDetailsId);
    final isAGuest = isOpenForAGuest(orderId);
    final before = _refundInfoModel?.form.piecesLeft;
    _isLoading = true;
    notifyListeners();

    String? said;
    bool isTaken = false;
    try {
      final http.StreamedResponse response = await refundServiceInterface
          .refundRequest(orderDetailsId, amount, refundReason, refundImage,
              more: {...choice.fields, if (isAGuest) ..._keyOf(orderId)},
              isAGuest: isAGuest);
      said = Upload.sentenceIn(await response.stream.bytesToString());
      if (response.statusCode == 200) {
        isAGuest
            ? await showGuestOrder(orderId)
            : await getRefundReqInfo(orderDetailsId);
        final left = isAGuest
            ? _guestOrder?.lines[orderDetailsId]?.form.piecesLeft
            : _refundInfoModel?.form.piecesLeft;
        isTaken = isRefundRequestedFor(orderDetailsId) ||
            (before != null && left != null && left < before);
      }
    } on Exception {
      // Without a connection there is no answer at all.
    }

    if (isTaken) {
      _imageFile = null;
      refundImage = [];
    }
    _isLoading = false;
    notifyListeners();

    final context = Get.context;
    if (context == null || !context.mounted) return;
    if (isTaken) Navigator.pop(context);
    showCustomSnackBarWidget(
        isTaken
            ? getTranslated('successfully_requested_for_refund', context)
            : said ?? getTranslated('could_not_be_sent', context),
        context,
        snackBarType: isTaken ? SnackBarType.success : SnackBarType.error);
    if (isTaken && !isAGuest) {
      Provider.of<OrderDetailsController>(context, listen: false)
          .getOrderDetails(orderId);
    }
  }

  Future<ApiResponseModel> getRefundReqInfo(int? orderDetailId) async {
    setSelectedOrderDetailsId(orderDetailId);
    _isRefund = true;
    _refusals.remove(orderDetailId);
    notifyListeners();

    ApiResponseModel apiResponse =
        await refundServiceInterface.getRefundInfo(orderDetailId);
    _isRefund = false;
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _refundInfoModel = RefundInfoModel.fromJson(apiResponse.response!.data);
    } else if (apiResponse.response?.statusCode == 202) {
      final Object? refusal = apiResponse.response!.data['message'];
      if (orderDetailId != null && refusal is String) {
        _refusals[orderDetailId] = refusal;
        LavkooTouch.error();
      }
    }
    notifyListeners();
    return apiResponse;
  }

  Future<ApiResponseModel> getRefundResult(
      BuildContext context, int? orderDetailId) async {
    _isLoading = true;
    ApiResponseModel apiResponse =
        await refundServiceInterface.getRefundResult(orderDetailId);
    _isLoading = false;
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _refundResultModel =
          RefundResultModel.fromJson(apiResponse.response!.data);
    }
    notifyListeners();
    return apiResponse;
  }

  /// Asks the platform to look again at a request that was refused or not answered. The shop's sentence where it does not take it, else null.
  Future<String?> askForASecondLook(int refundId, String message) async {
    _isLoading = true;
    notifyListeners();

    String? refusal = getTranslated('could_not_be_sent', Get.context!);
    try {
      final http.StreamedResponse response = await refundServiceInterface
          .askForASecondLook(refundId, message, refundImage);
      final said = Upload.sentenceIn(await response.stream.bytesToString());
      if (response.statusCode == 200) {
        refusal = null;
        refundImage = [];
      } else {
        refusal = said ?? refusal;
      }
    } on Exception {
      // Without a connection there is no answer at all.
    }
    _isLoading = false;
    notifyListeners();
    return refusal;
  }

  GuestOrder? _guestOrder;
  GuestOrder? get guestOrder => _guestOrder;
  String? _guestOrderId;
  String? _guestKey;

  bool isOpenForAGuest(String orderId) =>
      _guestKey != null && _guestOrderId == orderId;

  Map<String, String> _keyOf(String orderId) =>
      {'order_id': orderId, 'key': _guestKey ?? ''};

  /// Where the code went, or null where the shop sent none and has said why.
  Future<List<String>?> sendGuestCode(String orderId, String phone) async {
    final answer = await _askAsAGuest(
        'code', {'order_id': orderId, 'phone_number': phone});
    return answer == null
        ? null
        : [for (final place in answer['sent_to'] ?? const []) '$place'];
  }

  Future<bool> openGuestOrder(String orderId, String code) async {
    final answer =
        await _askAsAGuest('open', {'order_id': orderId, 'code': code});
    if (answer?['key'] case final String key) {
      _guestOrderId = orderId;
      _guestKey = key;
      await showGuestOrder(orderId);
    }
    return isOpenForAGuest(orderId);
  }

  Future<void> showGuestOrder(String orderId) async {
    final answer = await _askAsAGuest('show', _keyOf(orderId));
    if (answer == null) {
      _guestKey = null;
    } else {
      _guestOrder = GuestOrder.fromJson(answer);
    }
    notifyListeners();
  }

  Future<bool> callOffGuestOrder(String orderId) async {
    final isDone = await _askAsAGuest('call-off', _keyOf(orderId)) != null;
    if (isDone) await showGuestOrder(orderId);
    return isDone;
  }

  /// The form of one line of an order that is open for a guest, as the page of a request reads it.
  void takeFormOf(int orderDetailsId) {
    setSelectedOrderDetailsId(orderDetailsId);
    _refundInfoModel = RefundInfoModel(alreadyRequested: false)
      ..form = _guestOrder?.lines[orderDetailsId]?.form ?? const ReturnForm();
    notifyListeners();
  }

  Future<Map<String, dynamic>?> _askAsAGuest(
      String what, Map<String, dynamic> asked) async {
    _isLoading = true;
    notifyListeners();
    final ApiResponseModel answer =
        await refundServiceInterface.guestOrder(what, asked);
    _isLoading = false;
    notifyListeners();
    if (answer.response?.statusCode == 200) {
      return Map<String, dynamic>.from(answer.response!.data);
    }
    ApiChecker.checkApi(answer);
    return null;
  }

  void setSelectedOrderDetailsId(int? orderDetailsId) {
    _selectedOrderDetailsId = orderDetailsId;
  }

  /// Before another bought thing is asked about.
  void removeRefundDetails() {
    _refundResultModel = null;
    _refundInfoModel = null;
    notifyListeners();
  }
}
