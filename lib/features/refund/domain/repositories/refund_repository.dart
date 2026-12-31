import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/exception/api_error_handler.dart';
import 'package:syriapharmacy/data/datasource/remote/upload.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/refund/domain/repositories/refund_repository_interface.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:async';
import 'package:path/path.dart';
import 'package:http_parser/http_parser.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

class RefundRepository implements RefundRepositoryInterface {
  final DioClient? dioClient;
  RefundRepository({required this.dioClient});

  @override
  Future<http.StreamedResponse> refundRequest(int? orderDetailsId,
      double? amount, String refundReason, List<XFile?> file,
      {Map<String, String> more = const {}, bool isAGuest = false}) async {
    return _sendForm(
        isAGuest
            ? '${AppConstants.guestOrderUri}send-back'
            : AppConstants.refundRequestUri,
        fields: {
          'order_details_id': orderDetailsId.toString(),
          'amount': amount.toString(),
          'refund_reason': refundReason,
          ...more,
        },
        pictures: file,
        isAGuest: isAGuest);
  }

  @override
  Future<http.StreamedResponse> askForASecondLook(
          int refundId, String message, List<XFile?> images) =>
      _sendForm(AppConstants.secondLookUri,
          fields: {'refund_request_id': '$refundId', 'message': message},
          pictures: images);

  @override
  Future<ApiResponseModel> guestOrder(
      String what, Map<String, dynamic> asked) async {
    try {
      return ApiResponseModel.withSuccess(await dioClient!
          .post('${AppConstants.guestOrderUri}$what', data: asked));
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  Future<http.StreamedResponse> _sendForm(String address,
      {required Map<String, String> fields,
      required List<XFile?> pictures,
      bool isAGuest = false}) async {
    http.MultipartRequest request = http.MultipartRequest(
        'POST', Uri.parse('${AppConstants.baseUrl}$address'));
    if (!isAGuest) {
      request.headers.addAll(<String, String>{
        'Authorization':
            'Bearer ${Provider.of<AuthController>(Get.context!, listen: false).getUserToken()}'
      });
    }
    request.headers
        .addAll(dioClient?.uploadHeaders ?? const <String, String>{});
    for (final picture in pictures.nonNulls) {
      Uint8List list = await picture.readAsBytes();
      var part = http.MultipartFile(
          'images[]', picture.readAsBytes().asStream(), list.length,
          filename: basename(picture.path),
          contentType: MediaType('image', 'jpg'));
      request.files.add(part);
    }
    request.fields.addAll(fields);
    http.StreamedResponse response = await Upload.send(request);
    return response;
  }

  @override
  Future<ApiResponseModel> getRefundInfo(int? orderDetailsId) async {
    try {
      final response = await dioClient!.get(
          '${AppConstants.refundRequestPreReqUri}?order_details_id=$orderDetailsId');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> getRefundResult(int? orderDetailsId) async {
    try {
      final response = await dioClient!
          .get('${AppConstants.refundResultUri}?id=$orderDetailsId');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future add(value) {
    // TODO: implement add
    throw UnimplementedError();
  }

  @override
  Future delete(int id) {
    // TODO: implement delete
    throw UnimplementedError();
  }

  @override
  Future get(String id) {
    // TODO: implement get
    throw UnimplementedError();
  }

  @override
  Future getList({int? offset = 1}) {
    // TODO: implement getList
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body, int id) {
    // TODO: implement update
    throw UnimplementedError();
  }
}
