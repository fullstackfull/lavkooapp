import 'dart:convert';
import 'dart:io';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/refund/domain/models/refund_info_model.dart';
import 'package:syriapharmacy/features/refund/domain/models/refund_result_model.dart';
import 'package:syriapharmacy/features/refund/domain/services/refund_service_interface.dart';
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
  Future<void> refundRequest(String orderId, int orderDetailsId, double? amount,
      String refundReason) async {
    setSelectedOrderDetailsId(orderDetailsId);
    _isLoading = true;
    notifyListeners();

    String? said;
    bool isTaken = false;
    try {
      final http.StreamedResponse response = await refundServiceInterface
          .refundRequest(orderDetailsId, amount, refundReason, refundImage);
      said = _sentenceIn(await response.stream.bytesToString());
      if (response.statusCode == 200) {
        await getRefundReqInfo(orderDetailsId);
        isTaken = isRefundRequestedFor(orderDetailsId);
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
    if (isTaken) {
      Provider.of<OrderDetailsController>(context, listen: false)
          .getOrderDetails(orderId);
    }
  }

  /// What the shop said, which it writes as a sentence alone, as a message or as a list of errors.
  static String? _sentenceIn(String answer) {
    try {
      return switch (jsonDecode(answer)) {
        final String sentence => sentence,
        {'message': final String sentence} => sentence,
        {'errors': [{'message': final String sentence}, ...]} => sentence,
        _ => null,
      };
    } on FormatException {
      return null;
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
